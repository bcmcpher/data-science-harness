#!/usr/bin/env bash
#
# e2e-smoke.sh — end-to-end smoke test for the data-science-harness v1 vertical slice.
#
# Exercises the core loop that the planner skills drive, running DataLad natively, and ASSERTS
# the provenance outcomes at each step:
#
#   new-project        -> YODA + text2git dataset, plain BIDS scaffold, project.yaml state
#   propose-comparison -> analysis on its own cmp/* branch, recorded by its commit
#   run-comparison     -> provenanced run (inputs/cmd/outputs recorded, replayable)
#   containers-run     -> provenanced run inside a container, image hash annexed + recorded
#   checkpoint         -> clean, described snapshot
#   distributability   -> push to a sibling, clone it independently, `datalad get` the result
#   activity history   -> every harness commit carries DSH-Op/DSH-Stage lines, read via dsh-log
#
# This runs the raw DataLad commands the planners run (the skills themselves are agent prompts),
# with the single-message `DSH-*` form they use. The containers-run step exercises the extra provenance a plain `datalad run` cannot:
# it registers a container and records the container image's annex key (content hash) in the run
# commit, so `datalad rerun` re-fetches the exact image. That block is GATED — it self-skips
# unless the datalad-container extension, an apptainer/singularity runtime, and a .sif are all
# present. Provide an image via DSH_SIF=/path/to.sif; otherwise the block builds hello-world.sif
# from the local Docker `hello-world:latest` image (via `docker save` -> docker-archive://,
# because apptainer 1.1.x speaks too old a Docker API to read the daemon directly).
#
# The archive section always asserts the offline readiness gate for zenodo and osf, and prints
# SKIP lines for the OSF and DataCite live deposits, which have no test account and must never
# reach production. The Zenodo sandbox cycle (create, upload, metadata, publish, relate, new
# version) is GATED on DSH_ZENODO_SANDBOX_TOKEN and curl, talks only to sandbox.zenodo.org, never
# reads ZENODO_TOKEN, and deletes its unpublished draft if a step fails. Each run leaves two
# published sandbox records. See docs/testing/archive-sandbox.md.
#
# Requirements: git (with user.name/user.email set — DataLad needs an identity and `push`
# fails without one), python3, and a DataLad whose git-annex is >= 10.20230126.
#
# Exit codes: 0 = all assertions passed, 1 = a failure, 2 = cannot run here (missing tool or
# unset git identity). Setup commands go through `step`, which surfaces the failing command
# and its output; anything unwrapped is caught by an ERR trap that reports the line.
# Usage: tests/e2e-smoke.sh [workdir]     (workdir defaults to a fresh mktemp dir)

set -Eeuo pipefail

# ---------------------------------------------------------------------------- helpers
PASS=0; FAIL=0
ok()   { printf '  \033[32mPASS\033[0m %s\n' "$1"; PASS=$((PASS+1)); }
bad()  { printf '  \033[31mFAIL\033[0m %s\n' "$1"; FAIL=$((FAIL+1)); }
assert()      { if eval "$2"; then ok "$1"; else bad "$1  [check: $2]"; fi; }
assert_grep() { if grep -qE "$2" "$3" 2>/dev/null; then ok "$1"; else bad "$1  [/$2/ not in $3]"; fi; }
# The ledger validator exits 2 when pyyaml/jsonschema are absent. That is a skip, not a failure:
# only the first validation site handled it, so a missing jsonschema (with pyyaml present, which
# passes the `import yaml` gate on the blocks below) produced a wall of spurious FAILs.
skip() { printf '  SKIP: %s\n' "$1"; }
assert_ledger() { if [ "$2" -eq 2 ]; then skip "$1 — ledger validator dependency absent"; else assert "$1" "[ $2 -eq 0 ]"; fi; }
# tool_env_ready <name> [path-cmd] — true when tests/envs/<name> is synced and matches its lock.
# With path-cmd, an install already on PATH stands in when the env is not ready (tool_env then
# runs it as found). Otherwise it prints the skip reason: a missing or stale env is a setup state,
# not a harness defect.
ENVS_READY=" "
tool_env_ready() {
  local state
  if state=$("$REPO/bin/test-envs" check --quiet "$1" 2>&1); then ENVS_READY+="$1 "; return 0; fi
  if [ -n "${2:-}" ] && command -v "$2" >/dev/null 2>&1; then
    printf '  NOTE: %s env %s; using %s from PATH (%s)\n' "$1" "${state#"$1": }" "$2" "$(command -v "$2")"
    return 0
  fi
  skip "$1 env ${state#"$1": } — run bin/test-envs sync $1"
  return 1
}
# tool_env <name> <cmd...> — run a command with the env's bin/ first on PATH, in a subshell so the
# change does not reach later sections. Not activation: the gate scripts find the tool, and the
# env's python3, through PATH exactly as a user's install would be found. When the env was not
# ready (tool_env_ready fell back to PATH), PATH is left alone.
tool_env() {
  local name=$1; shift
  case "$ENVS_READY" in
    *" $name "*) ( PATH="$REPO/tests/envs/$name/.venv/bin:$PATH"; "$@" ) ;;
    *) ( "$@" ) ;;
  esac
}
# dsh <op> <stage> <subject> [extra DSH line]... — a harness commit message: one string, subject,
# blank line, DSH lines. Passed as a single -m, because DataLad keeps only the last of several.
dsh() { local op=$1 stage=$2 subj=$3; shift 3; printf '%s\n\nDSH-Op: %s\nDSH-Stage: %s' "$subj" "$op" "$stage"; for l in "$@"; do printf '\n%s' "$l"; done; }

WORKDIR="${1:-$(mktemp -d "${TMPDIR:-/tmp}/dsh-e2e.XXXXXX")}"
# The Zenodo sandbox block records what it would leave behind if it died: an unpublished deposition
# (ZCLEAN_DELETE) or a published record open for edit (ZCLEAN_DISCARD). zenodo_cleanup removes
# either before $WORKDIR, which holds the token's header file, is deleted. It ignores errors and
# never prints the token. Published records cannot be deleted and are left in place.
ZCLEAN_DELETE=""; ZCLEAN_DISCARD=""
zenodo_cleanup() {
  { [ -n "${ZAUTH:-}" ] && [ -f "$ZAUTH" ]; } || return 0
  if [ -n "$ZCLEAN_DELETE" ]; then
    if curl -fsS -X DELETE -H @"$ZAUTH" -o /dev/null "$ZAPI/deposit/depositions/$ZCLEAN_DELETE" >/dev/null 2>&1; then
      echo "  cleanup: deleted unpublished sandbox deposition $ZCLEAN_DELETE" >&2
    else
      echo "  cleanup: could not delete sandbox deposition $ZCLEAN_DELETE; remove it by hand" >&2
    fi
  fi
  if [ -n "$ZCLEAN_DISCARD" ]; then
    if curl -fsS -X POST -H @"$ZAUTH" -o /dev/null "$ZAPI/deposit/depositions/$ZCLEAN_DISCARD/actions/discard" >/dev/null 2>&1; then
      echo "  cleanup: discarded the open edit of sandbox record $ZCLEAN_DISCARD" >&2
    else
      echo "  cleanup: could not discard the edit of sandbox record $ZCLEAN_DISCARD; discard it by hand" >&2
    fi
  fi
  return 0
}
cleanup() { zenodo_cleanup; chmod -R u+w "$WORKDIR" 2>/dev/null || true; rm -rf "$WORKDIR"; }
trap cleanup EXIT
mkdir -p "$WORKDIR"
REPO="$(cd "$(dirname "$0")/.." && pwd)"   # repo root, for schemas/ + examples/
STEP_LOG="$WORKDIR/.step-output"

# `step` wraps a state-building command (as opposed to an assertion). Setup commands used to be
# written `cmd >/dev/null 2>&1`, which meant a failure under `set -e` killed the script with the
# log ending at the last PASS and no diagnostic whatsoever — the failure mode that made a real CI
# failure undiagnosable.
#
# Captures stdout AND stderr, not just stderr: DataLad reports failures as result records on
# stdout, so a failing `datalad push` leaves stderr empty and every useful detail on the stream a
# naive wrapper throws away. Output is shown only when the command fails, so a passing run stays
# as quiet as it was before.
step() {
  local desc="$1"; shift
  local rc=0
  "$@" >"$STEP_LOG" 2>&1 || rc=$?
  if [ "$rc" -ne 0 ]; then
    printf '\n  \033[31mABORT\033[0m %s (exit %d)\n' "$desc" "$rc" >&2
    printf '    command: %s\n' "$*" >&2
    if [ -s "$STEP_LOG" ]; then
      printf '    output (last 25 lines):\n' >&2
      tail -n 25 "$STEP_LOG" | sed 's/^/      /' >&2
    else
      printf '    (command produced no output)\n' >&2
    fi
    exit 1
  fi
}

# Backstop for anything not wrapped in `step` — reports where the script died rather than
# stopping mid-stream in silence.
on_err() {
  local rc=$? line="${1:-?}"
  printf '\n  \033[31mABORT\033[0m unhandled failure at %s line %s (exit %d)\n' \
         "$(basename "$0")" "$line" "$rc" >&2
  printf '    Re-run with: bash -x %s\n' "$0" >&2
  exit "$rc"
}
trap 'on_err $LINENO' ERR

# `rc_of CMD...` runs a command whose EXIT CODE is the thing being asserted, and echoes that code
# instead of letting `set -e` abort. `cmd; RC=$?` does NOT work under `set -e`: the shell exits on
# the failing command before the assignment runs, which silently made every exit-2 skip path below
# unreachable.
rc_of() {
  local rc=0
  "$@" >/dev/null 2>&1 </dev/null || rc=$?
  printf '%s' "$rc"
}

# ---------------------------------------------------------- preflight: tool availability
command -v datalad >/dev/null || { echo "SKIP: datalad not on PATH"; exit 2; }
command -v python3 >/dev/null || { echo "SKIP: python3 not on PATH"; exit 2; }
GA_VER=$(git-annex version 2>/dev/null | sed -n 's/^git-annex version: 10\.\([0-9]\{8\}\).*/\1/p')
if [ -z "${GA_VER:-}" ] || [ "$GA_VER" -lt 20230126 ]; then
  echo "SKIP: need git-annex >= 10.20230126 for modern DataLad (found: $(git-annex version 2>/dev/null | head -1))"
  exit 2
fi
if [ -z "$(git config --get user.email || true)" ] || [ -z "$(git config --get user.name || true)" ]; then
  echo "SKIP: git user.name/user.email are unset. DataLad warns on every invocation without them" >&2
  echo "      and \`datalad push\` fails, with the failure surfacing far from its cause. Set:" >&2
  echo "        git config --global user.name  'Your Name'" >&2
  echo "        git config --global user.email 'you@example.org'" >&2
  exit 2
fi
# stdout only: DataLad writes warnings to stderr, so `2>&1 | head -1` would report a warning as
# the version string — which is exactly what a runner with no git identity produced.
DL_VER="$(datalad --version 2>/dev/null | head -1)"
echo "Using ${DL_VER:-datalad <unknown>} / git-annex 10.${GA_VER}"   # DL_VER already reads "datalad X.Y.Z"
echo "Workdir: $WORKDIR"; echo

DS="$WORKDIR/demo-study"

# =========================================================== M2: new-project
echo "## new-project (create YODA+text2git dataset, BIDS scaffold, project.yaml)"
step "create YODA+text2git dataset" \
  datalad create -c text2git -c yoda --description "e2e demo study" "$DS"
cd "$DS"

cat > dataset_description.json <<'JSON'
{ "Name": "e2e demo study", "BIDSVersion": "1.9.0", "DatasetType": "raw" }
JSON
printf 'participant_id\tgroup\tage\n'                       > participants.tsv
printf 'sub-01\tA\t24\nsub-02\tB\t31\nsub-03\tA\t28\nsub-04\tB\t35\n' >> participants.tsv
printf 'code/\noutputs/\nderivatives/\ncontainers/\n'       > .bidsignore
mkdir -p derivatives && touch derivatives/.gitkeep
mkdir -p containers && printf 'name: demo-env\ndependencies: [python=3.10]\n' > containers/environment.yml

cat > code/stats.py <<'PY'
import csv, json, os, statistics as st
rows = list(csv.DictReader(open("participants.tsv"), delimiter="\t"))
a = [float(r["age"]) for r in rows if r["group"] == "A"]
b = [float(r["age"]) for r in rows if r["group"] == "B"]
res = {"n_A": len(a), "n_B": len(b), "mean_A": st.mean(a),
       "mean_B": st.mean(b), "diff": st.mean(b) - st.mean(a)}
os.makedirs("derivatives/cmp-group-diff-y", exist_ok=True)
json.dump(res, open("derivatives/cmp-group-diff-y/result.json", "w"), indent=2)
print("wrote", res)
PY

cat > project.yaml <<'YAML'
project:
  name: demo-study
  description: "e2e demo study"
  created: 2026-07-10T14:30:00Z
  dataset_root: .
  stack: python
products: []
obligations: []
YAML

step "save scaffold" datalad save -m "$(dsh new-project initialize "scaffold YODA+BIDS project demo-study — start the study")"

assert "dataset created (.datalad/ present)"          '[ -d .datalad ]'
assert "project.yaml is a real writable git file (not an annex symlink)" \
       '[ -f project.yaml ] && [ -w project.yaml ] && [ ! -L project.yaml ]'
assert "participants.tsv kept in git (text2git, not annexed)" '[ ! -L participants.tsv ]'
git log --oneline > "$WORKDIR/log1.txt"
assert_grep "scaffold commit recorded" "scaffold YODA\+BIDS" "$WORKDIR/log1.txt"

# ledger schema validation (Phase 1) — gated on pyyaml + jsonschema
LRC=0; python3 "$REPO/schemas/validate-ledger.py" project.yaml > "$WORKDIR/ledger.txt" 2>&1 || LRC=$?
if [ "$LRC" -eq 2 ]; then
  echo "  SKIP: ledger schema validation — $(cat "$WORKDIR/ledger.txt")"
else
  assert_ledger "scaffolded project.yaml validates against schemas/project.schema.json" "$LRC"
  ERC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" "$REPO/examples/project.yaml")
  assert_ledger "examples/project.yaml validates against schemas/project.schema.json" "$ERC"
fi

# =========================================================== M3: propose-comparison
echo; echo "## propose-comparison (named cmp/* branch, recorded by its commit)"
step "branch cmp/group-diff-y" git checkout -q -b cmp/group-diff-y
printf '# cmp/group-diff-y\n\nH: group B is older than group A (exploratory).\n' > code/cmp-group-diff-y.md
step "save propose-comparison" datalad save -m "$(dsh propose-comparison analyze "propose cmp/group-diff-y — group age difference, exploratory")"
assert "on comparison branch cmp/group-diff-y" '[ "$(git rev-parse --abbrev-ref HEAD)" = "cmp/group-diff-y" ]'

# =========================================================== M3: run-comparison
echo; echo "## run-comparison (provenanced datalad run)"
step "provenanced datalad run" \
  datalad run -m "$(dsh run-comparison analyze "run cmp/group-diff-y — group age difference")" \
  -i participants.tsv \
  -o derivatives/cmp-group-diff-y/result.json \
  "python3 code/stats.py"
RUNSHA=$(git rev-parse --short HEAD)

assert "result.json produced"       '[ -f derivatives/cmp-group-diff-y/result.json ]'
assert "computed diff == 7.0"       'grep -q "\"diff\": 7.0" derivatives/cmp-group-diff-y/result.json'
git show -s --format='%B' "$RUNSHA" > "$WORKDIR/runbody.txt"
assert_grep "run recorded as DATALAD RUNCMD" "DATALAD RUNCMD"     "$WORKDIR/runbody.txt"
assert_grep "provenance captured the command" '"cmd": "python3 code/stats.py"' "$WORKDIR/runbody.txt"
assert_grep "provenance captured inputs"      '"inputs"'          "$WORKDIR/runbody.txt"
assert_grep "provenance captured outputs"     '"outputs"'         "$WORKDIR/runbody.txt"

# =========================================================== containers-run (image-capture)
echo; echo "## containers-run (container image-capture provenance) [gated]"
# The command is `datalad containers-run` (plural) from the datalad-container extension. It
# registers a container, annexes the image, and records the image's annex key in the run commit
# — the extra provenance a bare `datalad run` cannot capture.
CR_RUNTIME="$(command -v apptainer || command -v singularity || true)"
SIF=""
if [ -n "${DSH_SIF:-}" ] && [ -f "$DSH_SIF" ]; then
  SIF="$DSH_SIF"
elif [ -n "$CR_RUNTIME" ] && command -v docker >/dev/null && docker image inspect hello-world:latest >/dev/null 2>&1; then
  # apptainer 1.1.x can't read the modern Docker daemon (API too old) -> go via docker-archive (offline)
  docker save hello-world:latest -o "$WORKDIR/hello-world.tar" >/dev/null 2>&1 \
    && "$CR_RUNTIME" build "$WORKDIR/hello-world.sif" "docker-archive://$WORKDIR/hello-world.tar" >/dev/null 2>&1 \
    && SIF="$WORKDIR/hello-world.sif"
fi
if ! datalad containers-add --help >/dev/null 2>&1; then
  echo "  SKIP: datalad-container extension not installed (no containers-add/containers-run)"
elif [ -z "$CR_RUNTIME" ]; then
  echo "  SKIP: no apptainer/singularity runtime on PATH"
elif [ -z "$SIF" ] || [ ! -f "$SIF" ]; then
  echo "  SKIP: no .sif available (set DSH_SIF=/path/to.sif, or make hello-world:latest available to Docker)"
else
  echo "  using runtime $(basename "$CR_RUNTIME"), image $SIF"
  step "containers-add demo-env" \
    datalad containers-add demo-env --url "$SIF" \
    --call-fmt "$(basename "$CR_RUNTIME") exec {img} {cmd}"
  # hello-world has no shell/python; the outer shell redirects the banner to a tracked output file
  step "containers-run demo-env" \
    datalad containers-run -m "$(dsh run-comparison analyze "hello banner — image-capture demo" "DSH-Binding: containers/$(basename "$CR_RUNTIME")@unknown")" \
    --container-name demo-env -o container-hello.txt \
    "/hello > container-hello.txt"
  datalad containers-list > "$WORKDIR/containers.txt" 2>/dev/null || true
  git show -s --format='%B' HEAD > "$WORKDIR/crbody.txt"

  assert_grep "container 'demo-env' registered"          "demo-env"        "$WORKDIR/containers.txt"
  assert "container image annexed (content hash captured, not a plain file)" \
         '[ -L .datalad/environments/demo-env/image ]'
  assert_grep "run recorded as DATALAD RUNCMD"           "DATALAD RUNCMD"  "$WORKDIR/crbody.txt"
  assert_grep "provenance captured the container image"  "\.datalad/environments/demo-env/image" "$WORKDIR/crbody.txt"
  assert_grep "image recorded as a run input (extra_inputs)" '"extra_inputs"' "$WORKDIR/crbody.txt"
  assert "container ran (banner output produced)" '[ -f container-hello.txt ]'
  assert_grep "container output is the hello-world banner" "Hello from Docker" "container-hello.txt"
fi

# =========================================================== M4: checkpoint
echo; echo "## checkpoint (clean described snapshot)"
echo "session notes" > code/NOTES.md
step "save checkpoint" datalad save -m "$(dsh checkpoint analyze "session notes — end of session")"
assert "working tree clean after checkpoint" '[ -z "$(git status --porcelain)" ]'
# ledger stayed schema-valid with no log: key (activity lives in the commits)
FRC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
assert_ledger "project.yaml schema-valid with no log: key" "$FRC"
assert "no skill wrote a ledger log" '! grep -q "^log:" project.yaml'

# =========================================================== manage-product (Phase 2: products[])
echo; echo "## manage-product (group a comparison into a product) [gated on pyyaml]"
# Simulates what analyze/manage-product records: upsert a product into the ledger's products[]
# registry grouping the cmp/group-diff-y comparison, then re-validate against the schema.
if ! python3 -c 'import yaml' 2>/dev/null; then
  echo "  SKIP: pyyaml not available"
else
  python3 - project.yaml <<'PY'
import sys, yaml
path = sys.argv[1]
with open(path) as fh:
    doc = yaml.safe_load(fh)
doc.setdefault("products", []).append({
    "id": "main-paper", "kind": "paper", "title": "X reduces Y",
    "status": "in-progress", "comparisons": ["cmp/group-diff-y"],
    "outputs": ["derivatives/cmp-group-diff-y/result.json"],
    "dois": [], "relations": [],
})
with open(path, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False)
PY
  step "save manage-product" datalad save -m "$(dsh manage-product analyze "group cmp/group-diff-y into main-paper — first product" "DSH-Product: main-paper")"
  MRC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
  assert_ledger "ledger valid after grouping a product" "$MRC"
  assert_grep "product 'main-paper' recorded in products[]" "id: main-paper"      "project.yaml"
  assert_grep "product groups the comparison branch"        "cmp/group-diff-y"    "project.yaml"
  assert "product save recorded as a tracked commit" \
         'git log -1 --format=%B | grep -q "^DSH-Op: manage-product$"'
fi

# =========================================================== govern/obligations (Phase 3)
echo; echo "## govern (preregister -> obligations[], then resolve) [gated on pyyaml]"
# Simulates govern/preregister recording a pending confirmatory obligation, then govern/obligations
# resolving it forward to met — exercising the ledger obligations[] registry (add + status change).
if ! python3 -c 'import yaml' 2>/dev/null; then
  echo "  SKIP: pyyaml not available"
else
  python3 - project.yaml <<'PY'
import sys, yaml
path = sys.argv[1]
with open(path) as fh:
    doc = yaml.safe_load(fh)
doc.setdefault("obligations", []).append({
    "id": "prereg-group-diff-y", "kind": "preregistration",
    "description": "H1 group difference in Y; frozen for cmp/group-diff-y",
    "due": "2026-09-01", "status": "pending", "ref": "https://osf.io/xxxxx"})
with open(path, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False)
PY
  step "save preregister" datalad save -m "$(dsh preregister govern "register cmp/group-diff-y — freeze the confirmatory spec" "DSH-Obligation: prereg-group-diff-y opened")"
  ORC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
  assert_ledger "ledger valid after adding a pending obligation" "$ORC"
  assert_grep "confirmatory obligation recorded as pending" "status: pending" "project.yaml"
  OBSHA=$(git rev-parse --short HEAD)
  python3 - project.yaml "$OBSHA" <<'PY'
import sys, yaml
path, sha = sys.argv[1], sys.argv[2]
with open(path) as fh:
    doc = yaml.safe_load(fh)
for ob in doc.get("obligations", []):
    if ob.get("id") == "prereg-group-diff-y":
        ob["status"] = "met"        # forward-only resolution; never deleted
        ob["resolved_by"] = sha     # the recorded action that met it, not an assertion
with open(path, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False)
PY
  step "save obligation resolution" datalad save -m "$(dsh obligations govern "resolve prereg-group-diff-y — registered run recorded" "DSH-Obligation: prereg-group-diff-y resolved")"
  ORC2=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
  assert_ledger "ledger valid after resolving obligation to met" "$ORC2"
  assert_grep "obligation resolved forward to met"        "status: met" "project.yaml"
  # An all-digit short SHA (~4% of commits) is dumped quoted, so it would be read as a number.
  assert_grep "resolution names the recorded action"      "resolved_by: '?$OBSHA'?" "project.yaml"
  # The schema forbids `met` without `resolved_by` — a status flip that records nothing is the
  # failure the obligations registry exists to prevent. Prove the constraint bites instead of
  # trusting it: strip the field in a throwaway copy and require a rejection.
  python3 - project.yaml "$WORKDIR/ledger-met-no-evidence.yaml" <<'PY'
import sys, yaml
src, dst = sys.argv[1], sys.argv[2]
with open(src) as fh:
    doc = yaml.safe_load(fh)
for ob in doc.get("obligations", []):
    ob.pop("resolved_by", None)
with open(dst, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False)
PY
  NORC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" "$WORKDIR/ledger-met-no-evidence.yaml")
  if [ "$NORC" -eq 2 ]; then
    skip "a met obligation with no resolved_by is rejected — ledger validator dependency absent"
  else
    assert "a met obligation with no resolved_by is rejected" "[ $NORC -eq 1 ]"
  fi
fi

# =========================================================== project/people (Phase 5: contributors[])
echo; echo "## project/people (credit a contributor w/ CRediT roles) [gated on pyyaml]"
# Simulates project/people upserting a contributor into the ledger contributors[] registry.
if ! python3 -c 'import yaml' 2>/dev/null; then
  echo "  SKIP: pyyaml not available"
else
  python3 - project.yaml <<'PY'
import sys, yaml
path = sys.argv[1]
with open(path) as fh:
    doc = yaml.safe_load(fh)
doc.setdefault("contributors", []).append({
    "name": "Ada Researcher",
    "orcid": "https://orcid.org/0000-0002-1825-0097",
    "roles": ["Conceptualization", "Formal analysis", "Writing – original draft"]})
with open(path, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False, allow_unicode=True)
PY
  step "save contributor credit" datalad save -m "$(dsh people manage "credit Ada Researcher — CRediT roles and ORCID")"
  PRC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
  assert_ledger "ledger valid after crediting a contributor" "$PRC"
  assert_grep "contributor recorded with an ORCID" "orcid:" "project.yaml"
fi

# =========================================================== dataset-release (Phase 2: tag+status)
echo; echo "## dataset-release (version + BIDS CHANGES + datalad version tag) [gated on pyyaml]"
# Simulates disseminate/dataset-release: write a CHANGES entry, tag the state via datalad, and
# flip the product to released. DOI minting is the gated archive-doer add-on (no creds here).
if ! python3 -c 'import yaml' 2>/dev/null; then
  echo "  SKIP: pyyaml not available"
else
  REL_VER=0.1.0
  printf '%s %s\n  - Initial release of main-paper outputs\n' "$REL_VER" "$(date +%F)" > CHANGES
  python3 - project.yaml <<'PY'
import sys, yaml
path = sys.argv[1]
with open(path) as fh:
    doc = yaml.safe_load(fh)
for prod in doc.get("products", []):
    if prod.get("id") == "main-paper":
        prod["status"] = "released"      # DOI stays unminted (no archive credentials)
with open(path, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False)
PY
  step "save release + version tag" \
    datalad save -m "$(dsh dataset-release disseminate "release main-paper v$REL_VER — first versioned state" "DSH-Product: main-paper")" --version-tag "v$REL_VER"
  RRC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
  assert_ledger "ledger valid after release (status -> released)" "$RRC"
  assert "BIDS CHANGES entry written"                      '[ -s CHANGES ]'
  git tag -l > "$WORKDIR/tags.txt"
  assert_grep "immutable version tag created via datalad save --version-tag" "v0\.1\.0" "$WORKDIR/tags.txt"
  assert_grep "product marked released in ledger"          "status: released"  "project.yaml"
  NDOI=$(python3 -c 'import yaml; print(sum(len(p.get("dois") or []) for p in yaml.safe_load(open("project.yaml")).get("products", []) if p.get("id") == "main-paper"))')
  assert "release recorded without a DOI (unminted, none fabricated)" "[ $NDOI -eq 0 ]"
fi

# =========================================================== archive readiness gate
echo; echo "## archive readiness gate (unminted without credentials)"
# The archive doer is an agent prompt, so this asserts the deterministic step it runs before any
# deposit: the toolbox's presence check. Without credentials it must refuse and name what is
# missing; with a credential present it must pass without echoing the secret.
READY="$REPO/plugins/archive-cli/scripts/check-readiness.sh"
URC=$(rc_of env -u ZENODO_TOKEN bash "$READY" zenodo)
assert "zenodo readiness exits 1 without ZENODO_TOKEN" "[ $URC -eq 1 ]"
env -u ZENODO_TOKEN bash "$READY" zenodo > "$WORKDIR/ready.txt" 2>&1 || true
assert_grep "readiness reports result: unminted"      "^result: unminted$"     "$WORKDIR/ready.txt"
assert_grep "readiness names the missing credential"  "^missing: ZENODO_TOKEN$" "$WORKDIR/ready.txt"
PRC=$(rc_of env ZENODO_TOKEN=dsh-sentinel-secret bash "$READY" zenodo)
assert "zenodo readiness exits 0 with a token present" "[ $PRC -eq 0 ]"
env ZENODO_TOKEN=dsh-sentinel-secret bash "$READY" zenodo > "$WORKDIR/ready-ok.txt" 2>&1 || true
assert "readiness never prints the credential value" '! grep -q dsh-sentinel-secret "$WORKDIR/ready-ok.txt"'
BRC=$(rc_of bash "$READY" figshare)
assert "unknown backend is a usage error (exit 2)" "[ $BRC -eq 2 ]"

# OSF has its own logic: the datalad-osf extension, plus OSF_TOKEN or both OSF_USERNAME and
# OSF_PASSWORD. Whether the extension is importable decides what a sentinel token reaches.
NOOSF=(env -u OSF_TOKEN -u OSF_USERNAME -u OSF_PASSWORD)
ORC=$(rc_of "${NOOSF[@]}" bash "$READY" osf)
assert "osf readiness exits 1 without credentials" "[ $ORC -eq 1 ]"
"${NOOSF[@]}" bash "$READY" osf > "$WORKDIR/ready-osf.txt" 2>&1 || true
assert_grep "osf readiness reports result: unminted" "^result: unminted$"  "$WORKDIR/ready-osf.txt"
assert_grep "osf readiness names OSF_TOKEN"          "^missing: OSF_TOKEN$" "$WORKDIR/ready-osf.txt"
"${NOOSF[@]}" OSF_USERNAME=dsh-sentinel-user bash "$READY" osf > "$WORKDIR/ready-osf-user.txt" 2>&1 || true
assert_grep "osf username without password still names OSF_TOKEN" "^missing: OSF_TOKEN$" "$WORKDIR/ready-osf-user.txt"
ORC=$(rc_of "${NOOSF[@]}" OSF_TOKEN=dsh-sentinel-secret bash "$READY" osf)
"${NOOSF[@]}" OSF_TOKEN=dsh-sentinel-secret bash "$READY" osf > "$WORKDIR/ready-osf-tok.txt" 2>&1 || true
assert "osf readiness never prints the credential value" '! grep -q dsh-sentinel-secret "$WORKDIR/ready-osf-tok.txt"'
if python3 -c 'import datalad_osf' 2>/dev/null; then
  assert "osf readiness exits 0 with a token and datalad-osf present" "[ $ORC -eq 0 ]"
else
  assert "osf readiness exits 1 with a token but no datalad-osf" "[ $ORC -eq 1 ]"
  assert_grep "osf readiness names the missing extension" "^missing: datalad-osf extension$" "$WORKDIR/ready-osf-tok.txt"
  assert "osf readiness does not ask for a token it has" '! grep -q "^missing: OSF_TOKEN$" "$WORKDIR/ready-osf-tok.txt"'
fi

# Live deposits that are deliberately not run. These do not look at credentials: an OSF or DataCite
# credential in the environment is a production one, and nothing here may publish to production.
# docs/testing/archive-sandbox.md says what each would need.
skip "OSF live deposit — no test account; not exercised by this suite"
skip "DataCite live deposit — no test account; not exercised by this suite"

# The credentialed branch publishes real records, so it runs only against the Zenodo sandbox and
# only when DSH_ZENODO_SANDBOX_TOKEN is set; ZENODO_TOKEN, which may be a production token, is never
# read. Sandbox DOIs carry the 10.5072 test prefix and resolve nowhere public, so the assertions
# check the prefix rather than resolution. The token goes through a header file so a failing `step`
# cannot print it in its command echo. Each step names the zenodo reference step it mirrors
# (plugins/archive-cli/skills/archive-cli/references/zenodo.md). Every run leaves two published sandbox records.
assert "archive-cli provides an archive-cli router skill" \
       "[ -f '$REPO/plugins/archive-cli/skills/archive-cli/SKILL.md' ]"
for ABK in osf zenodo datacite; do
  assert "archive-cli provides a $ABK reference" \
         "[ -f '$REPO/plugins/archive-cli/skills/archive-cli/references/$ABK.md' ]"
done
if [ -z "${DSH_ZENODO_SANDBOX_TOKEN:-}" ]; then
  echo "  SKIP: Zenodo sandbox deposit (set DSH_ZENODO_SANDBOX_TOKEN to run it)"
elif ! command -v curl >/dev/null; then
  echo "  SKIP: Zenodo sandbox deposit — curl not on PATH"
else
  echo "  Zenodo sandbox cycle: create, upload, metadata, publish, relate, new version"
  ZAPI=https://sandbox.zenodo.org/api
  ZAUTH="$WORKDIR/zenodo-auth.header"
  ( umask 077; printf 'Authorization: Bearer %s\n' "$DSH_ZENODO_SANDBOX_TOKEN" > "$ZAUTH" )
  # zj <file> <python expression over d> — one field of a saved JSON response.
  zj() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); v=eval(sys.argv[2]); print("" if v is None else v)' "$1" "$2"; }
  # zmeta <out> <title> <version> <related_identifiers JSON file> — the full metadata (skill step 7).
  zmeta() {
    python3 - "$@" <<'PY'
import json, sys
out, title, version, rel = sys.argv[1:5]
json.dump({"metadata": {
    "upload_type": "dataset",
    "title": title,
    "creators": [{"name": "Harness, Test"}],
    "description": "Created by tests/e2e-smoke.sh against the Zenodo sandbox.",
    "access_right": "open",
    "license": "cc-by-4.0",
    "version": version,
    "related_identifiers": json.load(open(rel)),
}}, open(out, "w"))
PY
  }
  ZTITLE="data-science-harness e2e sandbox deposit $(date -u +%FT%TZ)"
  # The earlier relation that relate must keep. Zenodo spells relation in lowerCamelCase.
  printf '[{"identifier": "https://github.com/neurodatascience/data-science-harness", "relation": "isDocumentedBy", "resource_type": "software"}]\n' \
    > "$WORKDIR/zrel0.json"

  # mirrors zenodo skill step 6 (deposit): create the deposition
  step "sandbox: create deposition" \
    curl -fsS -X POST -H @"$ZAUTH" -H 'Content-Type: application/json' -d '{}' \
         -o "$WORKDIR/zdep.json" "$ZAPI/deposit/depositions"
  ZID=$(zj "$WORKDIR/zdep.json" 'd["id"]')
  ZCLEAN_DELETE=$ZID
  ZBUCKET=$(zj "$WORKDIR/zdep.json" 'd["links"]["bucket"]')
  # mirrors zenodo skill step 6 (deposit): upload through the bucket
  printf 'data-science-harness e2e sandbox deposit, version 1\n' > "$WORKDIR/deposit.txt"
  step "sandbox: upload file to bucket" \
    curl -fsS -X PUT -H @"$ZAUTH" --upload-file "$WORKDIR/deposit.txt" -o /dev/null "$ZBUCKET/deposit.txt"
  # mirrors zenodo skill step 7 (deposit): set the full metadata
  zmeta "$WORKDIR/zmeta.json" "$ZTITLE" v0.1.0 "$WORKDIR/zrel0.json"
  step "sandbox: set metadata" \
    curl -fsS -X PUT -H @"$ZAUTH" -H 'Content-Type: application/json' --data @"$WORKDIR/zmeta.json" \
         -o /dev/null "$ZAPI/deposit/depositions/$ZID"
  # mirrors zenodo skill step 8 (deposit): publish, then read doi and conceptdoi from the response
  step "sandbox: publish" \
    curl -fsS -X POST -H @"$ZAUTH" -o "$WORKDIR/zpub.json" "$ZAPI/deposit/depositions/$ZID/actions/publish"
  ZCLEAN_DELETE=""
  ZDOI=$(zj "$WORKDIR/zpub.json" 'd.get("doi")')
  ZCONCEPT=$(zj "$WORKDIR/zpub.json" 'd.get("conceptdoi")')
  echo "  sandbox record $ZID: doi $ZDOI, concept doi $ZCONCEPT"
  assert "sandbox publish returned a test-prefix DOI (10.5072)" '[[ "$ZDOI" == 10.5072/* ]]'
  assert "sandbox publish returned a concept DOI"               '[ -n "$ZCONCEPT" ]'

  # mirrors zenodo skill step 9 (relate): edit, read, merge, write, republish, read back
  step "sandbox relate: open the published record for edit" \
    curl -fsS -X POST -H @"$ZAUTH" -o /dev/null "$ZAPI/deposit/depositions/$ZID/actions/edit"
  ZCLEAN_DISCARD=$ZID
  step "sandbox relate: read the current record" \
    curl -fsS -H @"$ZAUTH" -o "$WORKDIR/zcur.json" "$ZAPI/deposit/depositions/$ZID"
  # The skill's merge rule: keep existing entries and do not duplicate an identical one. Merging the
  # same new entry twice must still leave it once.
  python3 - "$WORKDIR/zcur.json" "$WORKDIR/zput.json" <<'PY'
import json, sys
meta = json.load(open(sys.argv[1]))["metadata"]
# Sending back the minted doi makes Zenodo treat it as external and reject the republish (400).
for k in ("doi", "prereserve_doi"):
    meta.pop(k, None)
rels = meta.get("related_identifiers") or []
new = {"identifier": "10.21105/joss.03262", "relation": "isSupplementTo", "resource_type": "publication-article"}
def same(a, b):
    return a.get("identifier", "").lower() == b["identifier"].lower() and a.get("relation") == b["relation"]
for _ in range(2):
    if not any(same(r, new) for r in rels):
        rels.append(dict(new))
meta["related_identifiers"] = rels
json.dump({"metadata": meta}, open(sys.argv[2], "w"))
PY
  step "sandbox relate: write the merged metadata" \
    curl -fsS -X PUT -H @"$ZAUTH" -H 'Content-Type: application/json' --data @"$WORKDIR/zput.json" \
         -o /dev/null "$ZAPI/deposit/depositions/$ZID"
  step "sandbox relate: republish" \
    curl -fsS -X POST -H @"$ZAUTH" -o /dev/null "$ZAPI/deposit/depositions/$ZID/actions/publish"
  ZCLEAN_DISCARD=""
  step "sandbox relate: read the record back" \
    curl -fsS -H @"$ZAUTH" -o "$WORKDIR/zafter.json" "$ZAPI/deposit/depositions/$ZID"
  NJOSS=$(zj "$WORKDIR/zafter.json" 'sum(1 for r in d["metadata"].get("related_identifiers", []) if r.get("identifier", "").lower().endswith("10.21105/joss.03262") and r.get("relation") == "isSupplementTo")')
  NKEEP=$(zj "$WORKDIR/zafter.json" 'sum(1 for r in d["metadata"].get("related_identifiers", []) if "neurodatascience/data-science-harness" in r.get("identifier", "") and r.get("relation") == "isDocumentedBy")')
  assert "relate added the new relation exactly once, as isSupplementTo" "[ $NJOSS -eq 1 ]"
  assert "relate kept the earlier relation exactly once"                 "[ $NKEEP -eq 1 ]"
  # shellcheck disable=SC2034  # read inside the assert string below
  ZDOI_AFTER=$(zj "$WORKDIR/zafter.json" 'd.get("doi")')
  assert "relate kept the record's DOI"                                  '[ "$ZDOI_AFTER" = "$ZDOI" ]'

  # mirrors zenodo skill step 6 (deposit, new-version branch): actions/newversion, links.latest_draft
  step "sandbox new version: create the draft" \
    curl -fsS -X POST -H @"$ZAUTH" -o "$WORKDIR/znv.json" "$ZAPI/deposit/depositions/$ZID/actions/newversion"
  ZDRAFT_URL=$(zj "$WORKDIR/znv.json" 'd["links"]["latest_draft"]')
  step "sandbox new version: read the draft" \
    curl -fsS -H @"$ZAUTH" -o "$WORKDIR/zdraft.json" "$ZDRAFT_URL"
  ZID2=$(zj "$WORKDIR/zdraft.json" 'd["id"]')
  ZCLEAN_DELETE=$ZID2
  ZBUCKET2=$(zj "$WORKDIR/zdraft.json" 'd["links"]["bucket"]')
  ZCARRIED=$(zj "$WORKDIR/zdraft.json" '",".join(f.get("filename") or f.get("key", "") for f in d.get("files") or []) or "none"')
  echo "  new-version draft $ZID2 carried files: $ZCARRIED"
  assert "new version is a different deposition" '[ "$ZID2" != "$ZID" ]'
  # A changed file under a new name, so publish succeeds whether or not the old file is carried over.
  printf 'data-science-harness e2e sandbox deposit, version 2\n' > "$WORKDIR/deposit-v2.txt"
  step "sandbox new version: upload the changed file" \
    curl -fsS -X PUT -H @"$ZAUTH" --upload-file "$WORKDIR/deposit-v2.txt" -o /dev/null "$ZBUCKET2/deposit-v2.txt"
  # mirrors zenodo skill step 7: the full metadata, with version set to the new tag
  zj "$WORKDIR/zafter.json" '__import__("json").dumps(d["metadata"].get("related_identifiers", []))' > "$WORKDIR/zrel1.json"
  zmeta "$WORKDIR/zmeta2.json" "$ZTITLE" v0.2.0 "$WORKDIR/zrel1.json"
  step "sandbox new version: set metadata" \
    curl -fsS -X PUT -H @"$ZAUTH" -H 'Content-Type: application/json' --data @"$WORKDIR/zmeta2.json" \
         -o /dev/null "$ZAPI/deposit/depositions/$ZID2"
  # mirrors zenodo skill step 8: publish
  step "sandbox new version: publish" \
    curl -fsS -X POST -H @"$ZAUTH" -o "$WORKDIR/zpub2.json" "$ZAPI/deposit/depositions/$ZID2/actions/publish"
  ZCLEAN_DELETE=""
  ZDOI2=$(zj "$WORKDIR/zpub2.json" 'd.get("doi")')
  ZCONCEPT2=$(zj "$WORKDIR/zpub2.json" 'd.get("conceptdoi")')
  echo "  sandbox record $ZID2: doi $ZDOI2, concept doi $ZCONCEPT2"
  assert "new version returned a test-prefix DOI (10.5072)" '[[ "$ZDOI2" == 10.5072/* ]]'
  assert "new version has its own DOI"                      '[ -n "$ZDOI2" ] && [ "$ZDOI2" != "$ZDOI" ]'
  assert "new version shares the concept DOI"               '[ -n "$ZCONCEPT2" ] && [ "$ZCONCEPT2" = "$ZCONCEPT" ]'
fi

# =========================================================== link-outputs (Phase 2 capstone)
echo; echo "## link-outputs (cross-link multiple products via DataCite relations) [gated on pyyaml]"
# The multi-product endgame: a second product (as a prior manage-product would create), then
# DataCite RelatedIdentifier links (with inverses) tying the two into one linked compendium.
if ! python3 -c 'import yaml' 2>/dev/null; then
  echo "  SKIP: pyyaml not available"
else
  python3 - project.yaml <<'PY'
import sys, yaml
path = sys.argv[1]
with open(path) as fh:
    doc = yaml.safe_load(fh)
prods = doc.setdefault("products", [])
by_id = {p["id"]: p for p in prods}
if "data-release" not in by_id:
    dr = {"id": "data-release", "kind": "dataset", "title": "Cohort BIDS dataset",
          "status": "planned", "comparisons": [], "outputs": ["."], "dois": [], "relations": []}
    prods.append(dr); by_id["data-release"] = dr
# DataCite RelatedIdentifier links + their inverses (internal product-to-product)
by_id["main-paper"].setdefault("relations", []).append({"relation": "IsSupplementedBy", "target": "data-release"})
by_id["data-release"].setdefault("relations", []).append({"relation": "IsSupplementTo", "target": "main-paper"})
with open(path, "w") as fh:
    yaml.safe_dump(doc, fh, sort_keys=False)
PY
  step "save link-outputs" datalad save -m "$(dsh link-outputs disseminate "link main-paper and data-release — DataCite relations both ways" "DSH-Product: main-paper" "DSH-Product: data-release")"
  KRC=$(rc_of python3 "$REPO/schemas/validate-ledger.py" project.yaml)
  assert_ledger "ledger valid after cross-linking products" "$KRC"
  NPROD=$(python3 -c 'import yaml; print(len(yaml.safe_load(open("project.yaml")).get("products",[])))')
  assert "ledger holds multiple products (>=2)"            "[ $NPROD -ge 2 ]"
  assert_grep "forward DataCite relation recorded (IsSupplementedBy)" "IsSupplementedBy" "project.yaml"
  assert_grep "inverse DataCite relation recorded (IsSupplementTo)"   "IsSupplementTo"   "project.yaml"
fi

# =========================================================== activity history (dsh-log)
echo; echo "## activity history (DSH-* commit lines read back with dsh-log)"
# Activity is recorded in the commit that makes each change, not in a ledger log. dsh-log reads
# the lines from the raw body — including from run commits, where DataLad's appended record hides
# them from git's own trailer parser.
DSHLOG="$REPO/plugins/datalad-cli/scripts/dsh-log.sh"
step "read the activity history" bash -c 'sh "$1" > "$2"' _ "$DSHLOG" "$WORKDIR/dshlog.jsonl"
hist() { python3 - "$WORKDIR/dshlog.jsonl" "$1" <<'PY'
import json, sys
rows = [json.loads(l) for l in open(sys.argv[1])]
sys.exit(0 if eval(sys.argv[2], {"rows": rows, "ops": [r["op"] for r in rows]}) else 1)
PY
}
for op_stage in new-project:initialize propose-comparison:analyze run-comparison:analyze checkpoint:analyze; do
  assert "dsh-log: ${op_stage%%:*} recorded with DSH-Stage ${op_stage#*:}" \
         "hist 'any(r[\"op\"] == \"${op_stage%%:*}\" and r[\"stage\"] == \"${op_stage#*:}\" for r in rows)'"
done
assert "dsh-log: the run commit is read past its run record (run: true)" \
       "hist 'any(r[\"op\"] == \"run-comparison\" and r[\"run\"] and r[\"sha\"].startswith(\"$(git rev-parse "$RUNSHA")\"[:7]) for r in rows)'"
assert "git's trailer parser misses the run commit's DSH lines (why dsh-log parses bodies)" \
       '[ -z "$(git log -1 --format="%(trailers:key=DSH-Op)" "$RUNSHA")" ]'
assert "dsh-log: every harness commit has exactly one op" "hist 'all(r[\"op\"] for r in rows)'"
if python3 -c 'import yaml' 2>/dev/null; then
  assert "dsh-log: product and obligation lines recorded" \
         "hist '\"main-paper\" in sum((r[\"product\"] for r in rows), []) and \"prereg-group-diff-y resolved\" in sum((r[\"obligation\"] for r in rows), [])'"
  assert "dsh-log: the release is recorded" "hist '\"dataset-release\" in ops'"
fi

# =========================================================== Distributability (D)
echo; echo "## distributability (push to sibling -> clone -> datalad get)"
SIB="$WORKDIR/sibling"; CLONE="$WORKDIR/clone"
step "create sibling 'localsib'" datalad create-sibling -s localsib "$SIB"
step "push to sibling" datalad push --to localsib
# NB: dump to a file and grep the file — piping into `grep -q` makes grep exit on first match,
# which SIGPIPEs the producer and, under `set -o pipefail`, falsely fails the assertion.
datalad siblings > "$WORKDIR/sibs.txt" 2>/dev/null || true
assert_grep "sibling 'localsib' registered" "localsib" "$WORKDIR/sibs.txt"
step "clone the sibling independently" datalad clone "$SIB" "$CLONE"
# the run commit lives on cmp/group-diff-y; check all distributed refs, not just default HEAD
step "read the clone's history" \
  bash -c 'git -C "$1" log --oneline --all > "$2"' _ "$CLONE" "$WORKDIR/clonelog.txt"
assert_grep "independent clone has the run history (across all pushed branches)" \
            "DATALAD RUNCMD" "$WORKDIR/clonelog.txt"
step "check out cmp/group-diff-y in the clone" git -C "$CLONE" checkout -q cmp/group-diff-y
step "datalad get the annexed result" \
  datalad -C "$CLONE" get derivatives/cmp-group-diff-y/result.json
assert "annexed result retrievable from sibling (datalad get)" \
       'grep -q "\"diff\": 7.0" "$CLONE/derivatives/cmp-group-diff-y/result.json"'

# =========================================================== liab (deployment plan, never an apply)
echo; echo "## liab (tool gate; a deploy plan touches no network) [gated on pyinfra]"
# The liab doer is an agent prompt, so this asserts the deterministic parts: the tool gate, that the
# skill behind it exists, that an unbuilt tool is a usage error, and — the important one — that the
# plan path produces a plan and performs NO network operation. The apply path is deliberately not
# tested: it needs a disposable host, and the doer states that verification gap rather than implying
# coverage.
LIABCHK="$REPO/plugins/liab-cli/scripts/check-tools.sh"
assert "liab-cli provides a liab-cli router skill" \
       "[ -f '$REPO/plugins/liab-cli/skills/liab-cli/SKILL.md' ]"
assert "liab-cli provides a pyinfra reference" \
       "[ -f '$REPO/plugins/liab-cli/skills/liab-cli/references/pyinfra.md' ]"
PRC=$(rc_of bash "$LIABCHK" pyinfra)
assert "pyinfra gate answers available (0) or unavailable (1)" "[ $PRC -eq 0 ] || [ $PRC -eq 1 ]"
assert "liab-cli provides a forgejo reference" \
       "[ -f '$REPO/plugins/liab-cli/skills/liab-cli/references/forgejo.md' ]"
# forgejo is credential-gated rather than binary-gated. With nothing exported it must refuse and name
# both what is missing and how to supply it; a self-hosted instance has no default hostname, so
# FORGEJO_URL is a hard requirement rather than something to infer.
FJRC=$(rc_of env -u FORGEJO_URL -u FORGEJO_TOKEN bash "$LIABCHK" forgejo)
assert "forgejo gate refuses (exit 1) with no instance or token exported" "[ $FJRC -eq 1 ]"
env -u FORGEJO_URL -u FORGEJO_TOKEN bash "$LIABCHK" forgejo > "$WORKDIR/forgejo-gate.txt" 2>&1 || true
assert_grep "the forgejo gate names the missing instance URL" \
            "FORGEJO_URL" "$WORKDIR/forgejo-gate.txt"
FJRC2=$(rc_of env FORGEJO_URL=https://git.invalid FORGEJO_TOKEN=not-a-real-token bash "$LIABCHK" forgejo)
assert "forgejo gate is satisfied by presence alone (0), or reports a missing client (1)" \
       "[ $FJRC2 -eq 0 ] || [ $FJRC2 -eq 1 ]"
env FORGEJO_URL=https://git.invalid FORGEJO_TOKEN=not-a-real-token bash "$LIABCHK" forgejo \
    > "$WORKDIR/forgejo-gate-ok.txt" 2>&1 || true
# The point of the note: a token that is present and revoked passes this check and fails at the
# instance, and the gate has to say so on the path where it is most likely to be misread.
assert_grep "the forgejo gate states a present token is not a valid one" \
            "not a valid one" "$WORKDIR/forgejo-gate-ok.txt"
LUNKRC=$(rc_of bash "$LIABCHK" bogus)
assert "unknown liab tool is a usage error (exit 2)" "[ $LUNKRC -eq 2 ]"
# The gate must say what it did not check, on BOTH paths. An `available` answer is exactly when a
# green check is most likely to be mistaken for deployment readiness.
bash "$LIABCHK" pyinfra > "$WORKDIR/pyinfra-gate.txt" 2>&1 || true
assert_grep "the pyinfra gate states it cannot verify host reachability" \
            "does not and cannot verify" "$WORKDIR/pyinfra-gate.txt"
if [ "$PRC" -ne 0 ]; then
  skip "pyinfra unusable — $(grep -h '^missing: ' "$WORKDIR/pyinfra-gate.txt" | sed 's/^missing: //')"
  echo "    $(grep -h '^enable: ' "$WORKDIR/pyinfra-gate.txt" | sed 's/^enable: //')"
else
  LIABDIR="$WORKDIR/liab"
  mkdir -p "$LIABDIR"
  # An @local inventory is the only target a test may name. A plan against a real hostname would be
  # a network operation, which is the thing this block exists to rule out.
  cat > "$LIABDIR/inventory.py" <<'INVEOF'
hosts = ["@local"]
INVEOF
  cat > "$LIABDIR/deploy.py" <<'DEPEOF'
from pyinfra.operations import files

files.directory(
    name="Create the git-annex serving root",
    path="/tmp/dsh-liab-e2e-annex",
    present=True,
)
DEPEOF
  PLANRC=$(rc_of bash -c "cd '$LIABDIR' && pyinfra inventory.py deploy.py --dry > '$WORKDIR/liab-plan.log' 2>&1")
  if [ "$PLANRC" -ne 0 ]; then
    echo "  note: pyinfra --dry exited $PLANRC; last lines of $WORKDIR/liab-plan.log:"
    tail -5 "$WORKDIR/liab-plan.log" | sed 's/^/    /'
  fi
  assert "a --dry plan is produced against an @local inventory" "[ $PLANRC -eq 0 ]"
  assert "the plan names the operation it would perform" \
         "grep -qi 'git-annex serving root\|files.directory' '$WORKDIR/liab-plan.log'"
  # The whole point of plan-only: the directory the deploy would create must not exist afterwards.
  assert "a plan changed nothing on the host" "[ ! -d /tmp/dsh-liab-e2e-annex ]"
fi

# =========================================================== compendium (MyST article build)
echo; echo "## compendium (tool gate; a scaffolded MyST project builds) [gated on mystmd]"
# The compendium doer is an agent prompt, so this asserts the deterministic parts: the tool gate,
# that the skill behind it exists, that a request for an unbuilt tool is a usage error rather than
# an `unavailable` answer, and that a minimal MyST project actually builds. What it deliberately
# does NOT assert is reproducibility — a MyST project whose figures are committed images builds
# perfectly and reproduces nothing, which is why figure provenance is the doer's check and not a
# property of a green build.
COMPCHK="$REPO/plugins/compendium-cli/scripts/check-tools.sh"
assert "compendium-cli provides a compendium-cli router skill" \
       "[ -f '$REPO/plugins/compendium-cli/skills/compendium-cli/SKILL.md' ]"
assert "compendium-cli provides a myst reference" \
       "[ -f '$REPO/plugins/compendium-cli/skills/compendium-cli/references/myst.md' ]"
# --project names where a package.json-declared mystmd lives; without it the gate would answer from
# the e2e's scaffolded dataset, which has no node_modules, and report a tool the repo does have as
# unavailable.
MRC=$(rc_of bash "$COMPCHK" myst --project "$REPO")
assert "myst gate answers available (0) or unavailable (1)" "[ $MRC -eq 0 ] || [ $MRC -eq 1 ]"
# jupyter-book, repo2data and mcp-scaffold now have references behind them, so the gate must answer
# available/unavailable rather than the usage error it returned while they were unbuilt.
for BUILT in jupyter-book repo2data mcp-scaffold; do
  assert "compendium-cli provides a $BUILT reference" \
         "[ -f '$REPO/plugins/compendium-cli/skills/compendium-cli/references/$BUILT.md' ]"
  BRC=$(rc_of bash "$COMPCHK" "$BUILT")
  assert "$BUILT gate answers available (0) or unavailable (1)" "[ $BRC -eq 0 ] || [ $BRC -eq 1 ]"
done
# mcp-scaffold wraps no external tool: what it needs is the structural checker the emitted bundle
# must satisfy. The bundle format claim is only worth something if something checks it, so the
# reference bundle -- the shape mcp-scaffold emits -- is linted here with the harness's own lint.
BUNDLE="$REPO/plugins/compendium-cli/references/example-agent-bundle"
assert "a reference agent bundle exists to emit against" "[ -f '$BUNDLE/.claude-plugin/marketplace.json' ]"
BLRC=$(rc_of python3 "$REPO/tests/lint-plugins.py" "$BUNDLE")
assert "the reference agent bundle passes the harness's structural lint (0 errors)" "[ $BLRC -eq 0 ]"
python3 "$REPO/tests/lint-plugins.py" "$BUNDLE" > "$WORKDIR/bundle-lint.txt" 2>&1 || true
assert_grep "the bundle lint reports zero errors explicitly" "0 error\\(s\\)" "$WORKDIR/bundle-lint.txt"
# Not asserted, deliberately: that the bundle's MCP server starts, or that its reproduction test
# passes. The test raises NotImplementedError on purpose -- a reproduction test that passed without
# comparing anything against a recorded result is the thing mcp-scaffold refuses to emit.
UNKRC=$(rc_of bash "$COMPCHK" bogus)
assert "unknown compendium tool is a usage error (exit 2)" "[ $UNKRC -eq 2 ]"
if [ "$MRC" -ne 0 ]; then
  # Quote the gate's own reason rather than assuming "not installed": present-but-unrunnable and
  # absent are different problems with different fixes, and the gate already distinguishes them.
  bash "$COMPCHK" myst --project "$REPO" > "$WORKDIR/myst-gate.txt" 2>&1 || true
  skip "myst unusable — $(grep -h '^missing: ' "$WORKDIR/myst-gate.txt" | sed 's/^missing: //')"
  echo "    $(grep -h '^enable: ' "$WORKDIR/myst-gate.txt" | sed 's/^enable: //')"
else
  MYSTPROJ="$WORKDIR/article"
  mkdir -p "$MYSTPROJ"
  cat > "$MYSTPROJ/myst.yml" <<'MYSTEOF'
version: 1
project:
  id: e2e-smoke-article
  title: An article scaffolded by the e2e smoke test
  toc:
    - file: paper.md
site:
  template: book-theme
MYSTEOF
  cat > "$MYSTPROJ/paper.md" <<'MDEOF'
# Results

The comparison produced a difference of 7.0.
MDEOF
  # Resolve myst the way the gate script does: a global install, else the project-local one a
  # package.json declaration provides after `npm ci`. CI has only the second, and it needs an
  # absolute path because the build runs from the scaffolded project directory.
  if command -v myst >/dev/null 2>&1; then
    MYSTBIN=$(command -v myst)
  else
    MYSTBIN="$REPO/node_modules/.bin/myst"
  fi
  # Not `step`: a build failure is the thing under test, and aborting the whole suite on it would
  # hide every later assertion. Capture the result and assert on it.
  BUILDRC=$(rc_of bash -c "cd '$MYSTPROJ' && '$MYSTBIN' build --html > '$WORKDIR/myst-build.log' 2>&1")
  if [ "$BUILDRC" -ne 0 ]; then
    echo "  note: myst build exited $BUILDRC; last lines of $WORKDIR/myst-build.log:"
    tail -5 "$WORKDIR/myst-build.log" | sed 's/^/    /'
  fi
  assert "a scaffolded MyST project builds successfully" "[ $BUILDRC -eq 0 ]"
  assert "the build produced output" "[ -d '$MYSTPROJ/_build' ]"
fi

# =========================================================== containers-cli (runtime gates)
echo; echo "## containers-cli (runtime gates; the pins the toolbox will not waive) [gated on runtimes]"
# Deliberately NOT asserted here: that a Dockerfile builds, that an image converts, or that a .sif
# runs on a cluster. The containers-run block above already does a real docker->apptainer conversion
# when the runtimes are present; what this block checks is that each gate answers correctly and that
# the two pinning rules are actually written down where a skill will read them.
CONCHK="$REPO/plugins/containers-cli/scripts/check-runtimes.sh"
assert "containers-cli ships the runtime gate" "[ -x '$CONCHK' ]"
assert "containers-cli provides a containers-cli router skill" \
       "[ -f '$REPO/plugins/containers-cli/skills/containers-cli/SKILL.md' ]"
for CSKILL in dockerfile neurodocker repronim-containers oci-build apptainer; do
  assert "containers-cli provides a $CSKILL reference" \
         "[ -f '$REPO/plugins/containers-cli/skills/containers-cli/references/$CSKILL.md' ]"
done
for RT in docker podman apptainer oci digest neurodocker; do
  RTRC=$(rc_of bash "$CONCHK" "$RT")
  assert "runtime gate answers available (0) or unavailable (1) for $RT" \
         "[ $RTRC -eq 0 ] || [ $RTRC -eq 1 ]"
done
UNKRT=$(rc_of bash "$CONCHK" bogus)
assert "unknown container runtime is a usage error (exit 2)" "[ $UNKRT -eq 2 ]"

# Rootless vs rootful is the one question this gate answers that a presence check cannot. A rootful
# docker is `available` and still unusable to someone outside the docker group, so the gate must say
# so rather than reporting it as plainly available.
bash "$CONCHK" docker > "$WORKDIR/docker-gate.txt" 2>&1 || true
if grep -q '^result: available' "$WORKDIR/docker-gate.txt"; then
  assert_grep "docker gate states rootless or rootful rather than bare availability" \
              "rootless|rootful" "$WORKDIR/docker-gate.txt"
  if grep -q rootful "$WORKDIR/docker-gate.txt"; then
    assert_grep "a rootful docker carries an explicit caveat" "^caveat: " "$WORKDIR/docker-gate.txt"
  fi
else
  skip "docker unusable - $(grep -h '^missing: ' "$WORKDIR/docker-gate.txt" | sed 's/^missing: //')"
fi

OCIRC=$(rc_of bash "$CONCHK" oci)
if [ "$OCIRC" -ne 0 ]; then
  bash "$CONCHK" oci > "$WORKDIR/oci-gate.txt" 2>&1 || true
  skip "no OCI builder - $(grep -h '^missing: ' "$WORKDIR/oci-gate.txt" | sed 's/^missing: //')"
  echo "    $(grep -h '^enable: ' "$WORKDIR/oci-gate.txt" | sed 's/^enable: //')"
else
  assert_grep "the OCI gate names which builder it selected and why" \
              "selected:" <(bash "$CONCHK" oci)
fi

# The apptainer<->Docker archive path is the most easily-lost fact in this capability: apptainer
# 1.1.x cannot read a modern Docker daemon, and the failure reads as a broken image rather than an
# API mismatch. Assert it is written in the reference, not only remembered by an agent.
APPSKILL="$REPO/plugins/containers-cli/skills/containers-cli/references/apptainer.md"
assert_grep "the apptainer reference carries the docker-archive path"  "docker-archive://" "$APPSKILL"
assert_grep "the apptainer reference warns against docker-daemon"      "docker-daemon://"  "$APPSKILL"
assert "the apptainer reference forbids rather than recommends docker-daemon" \
       "grep -q 'Never use .docker-daemon' '$APPSKILL'"

# The two pins the capability exists to hold. Both produce containers that run and do not rebuild,
# so both have to be refusals in the reference text rather than advice.
DFSKILL="$REPO/plugins/containers-cli/skills/containers-cli/references/dockerfile.md"
assert_grep "the dockerfile reference refuses a mutable tag as a pin"  "tag is not a pin"  "$DFSKILL"
assert_grep "the dockerfile reference distinguishes unpinned from over-pinned" "over-pinned" "$DFSKILL"
assert_grep "the dockerfile reference names the three environment kinds" "derived" "$DFSKILL"

# Neurodocker and ReproNim/containers (repronim-containers). Both must stay cheap on disk: nothing
# here pulls an image, the catalog clone is metadata only, and an image run needs a second opt-in.
NDSKILL="$REPO/plugins/containers-cli/skills/containers-cli/references/neurodocker.md"
RNSKILL="$REPO/plugins/containers-cli/skills/containers-cli/references/repronim-containers.md"
assert_grep "the neurodocker reference refuses an unversioned software flag" "Never generate with an unversioned" "$NDSKILL"
assert_grep "the neurodocker reference records its own version beside the recipe" "neurodocker.sh" "$NDSKILL"
assert_grep "the repronim-containers reference never fetches during a lookup" "Never fetch annex content" "$RNSKILL"
assert_grep "the repronim-containers reference removes its temporary clone" "Never leave the temporary clone" "$RNSKILL"
assert_grep "the neurodocker gate never pulls" "never pulls" "$CONCHK"

# --- neurodocker generate (offline). A fake all-zero digest: generation renders templates and
# never resolves the base, which is also what makes it runnable with no network.
if tool_env_ready neurodocker; then
  NDGRC=$(rc_of tool_env neurodocker bash "$CONCHK" neurodocker)
  assert "the neurodocker gate sees the env's binary through PATH" "[ $NDGRC -eq 0 ]"
  NDBASE="debian@sha256:0000000000000000000000000000000000000000000000000000000000000000"
  NDARGS=(generate docker --pkg-manager apt --base-image "$NDBASE" --jq version=1.6 method=binaries)
  rm -f "$WORKDIR/nd.Dockerfile"   # a reused workdir must not let a stale recipe pass the greps
  if unshare -rn true 2>/dev/null; then
    NDRC=$(cd "$WORKDIR" && rc_of tool_env neurodocker sh -c 'unshare -rn neurodocker "$@" > nd.Dockerfile' _ "${NDARGS[@]}")
    assert "neurodocker generates a Dockerfile with no network (unshare -rn)" "[ $NDRC -eq 0 ]"
  else
    NDRC=$(cd "$WORKDIR" && rc_of tool_env neurodocker sh -c 'neurodocker "$@" > nd.Dockerfile' _ "${NDARGS[@]}")
    assert "neurodocker generates a Dockerfile" "[ $NDRC -eq 0 ]"
    skip "offline generation not checked — unshare -rn unavailable"
  fi
  assert_grep "the generated FROM carries the digest" "^FROM ${NDBASE}\$" "$WORKDIR/nd.Dockerfile"
  assert_grep "the generated recipe installs the pinned version" "jq-1\.6" "$WORKDIR/nd.Dockerfile"
  NDNOV=$(rc_of tool_env neurodocker neurodocker generate docker --pkg-manager apt --base-image "$NDBASE" --jq method=binaries)
  assert "neurodocker itself fails a jq flag with no version=" "[ $NDNOV -ne 0 ]"
  NDVER=$(tool_env neurodocker neurodocker --version 2>/dev/null </dev/null || true)
  assert "neurodocker --version names a version for the recipe header" \
         "printf '%s' '$NDVER' | grep -qE '^neurodocker version [0-9]'"
fi

# --- ReproNim/containers catalog (metadata only). Gated on DSH_NET=1: a ~17 MB git clone, no annex
# content. The image run below needs DSH_NET_IMAGES=1 as well, and uses the 2.7 MB test image.
if ! datalad containers-add --help >/dev/null 2>&1; then
  skip "ReproNim catalog — datalad-container extension not installed"
elif [ "${DSH_NET:-}" != 1 ]; then
  skip "ReproNim catalog needs network — set DSH_NET=1"
else
  RNSUP="$WORKDIR/rn-sup"; rm -rf "$RNSUP"
  datalad -l error create "$RNSUP" >/dev/null
  RNRC=$(cd "$RNSUP" && rc_of datalad -l error clone -d . ///repronim/containers containers/repronim)
  assert "///repronim/containers installs as a subdataset at containers/repronim" \
         "[ $RNRC -eq 0 ] && [ -f '$RNSUP/containers/repronim/.datalad/config' ]"
  if [ "$RNRC" -eq 0 ]; then
    (cd "$RNSUP" && datalad containers-list -r) > "$WORKDIR/rn-list.txt" 2>/dev/null || true
    assert_grep "containers-list -r names subdataset images with the path prefix" \
                "^containers/repronim/bids-mriqc " "$WORKDIR/rn-list.txt"
    RNCFG="$RNSUP/containers/repronim/.datalad/config"
    assert "the registered call format runs through scripts/singularity_cmd" \
           "git config -f '$RNCFG' datalad.containers.bids-fmriprep.cmdexec | grep -q 'scripts/singularity_cmd'"
    RNPRESENT=$(git -C "$RNSUP/containers/repronim" annex find --in here 2>/dev/null | wc -l)
    assert "the clone fetched no image content" "[ $RNPRESENT -eq 0 ]"
    RNKEY=$(git -C "$RNSUP/containers/repronim" annex lookupkey images/bids/bids-mriqc--24.0.2.sif 2>/dev/null || true)
    assert "an image's size is readable from its annex key before any fetch" \
           "printf '%s' '$RNKEY' | grep -qE -- '-s[0-9]+--'"
    # The lookup script exactly as the skill ships it, between its begin/end markers, with only the
    # source swapped for the local clone (offline) or for a path that does not exist (a failed
    # clone). It runs from $WORKDIR, where no containers/repronim is installed, so it must take the
    # temporary-clone path, and the clone it names on its tmpclone: line must be gone afterwards.
    sed -n '/# repronim-lookup:begin/,/# repronim-lookup:end/p' "$RNSKILL" | sed '1d;$d;s/^   //' \
      > "$WORKDIR/rn-lookup.sh"
    assert "the skill ships its lookup between begin/end markers" "grep -q '^LOOKUP\$' '$WORKDIR/rn-lookup.sh'"
    rn_lookup() {  # rn_lookup <source> <tool> <version> -> output in $WORKDIR/rn-lookup.out
      sed -e "s#///repronim/containers#$1#" -e "s#\"<tool>\" \"<version>\"#\"$2\" \"$3\"#" "$WORKDIR/rn-lookup.sh" \
        > "$WORKDIR/rn-lookup-run.sh"
      (cd "$WORKDIR" && bash "$WORKDIR/rn-lookup-run.sh") > "$WORKDIR/rn-lookup.out" 2>&1 </dev/null || true
    }
    rn_lookup "$RNSUP/containers/repronim" fmriprep 23.2.0
    assert_grep "the lookup finds an unregistered older version as a file match" \
                "^file: images/bids/bids-fmriprep--23\.2\.0\.sing version=23\.2\.0 unregistered bytes=[0-9]+ fetched=no\$" \
                "$WORKDIR/rn-lookup.out"
    RNTMPC=$(sed -n 's/^tmpclone: //p' "$WORKDIR/rn-lookup.out")
    assert "the lookup's temporary clone is gone after it exits" "[ -n '$RNTMPC' ] && [ ! -e '$RNTMPC' ]"
    rn_lookup "$RNSUP/containers/repronim" mriqc ""
    assert_grep "the lookup marks the registered version and its size" \
                "registered:bids-mriqc bytes=[0-9]+ fetched=no" "$WORKDIR/rn-lookup.out"
    assert_grep "a registered match carries its call format" "^  cmdexec: .*singularity_cmd" "$WORKDIR/rn-lookup.out"
    rn_lookup "$WORKDIR/no-such-catalog" fmriprep 23.2.0
    assert_grep "a failed clone reports not checked, not no match" "^catalog: not checked" "$WORKDIR/rn-lookup.out"
    RNTMPC=$(sed -n 's/^tmpclone: //p' "$WORKDIR/rn-lookup.out")
    assert "the temporary clone is gone after a failed clone too" "[ -n '$RNTMPC' ] && [ ! -e '$RNTMPC' ]"
    if [ "${DSH_NET_IMAGES:-}" != 1 ]; then
      skip "ReproNim image run — set DSH_NET_IMAGES=1 (fetches the 2.7 MB arg-test image)"
    elif ! command -v singularity >/dev/null 2>&1; then
      skip "ReproNim image run — no singularity on PATH (the registered call format names it)"
    else
      RNRUN=$(cd "$RNSUP" && rc_of datalad -l error containers-run -n containers/repronim/arg-test \
              -m "arg-test" -o rn-arg.txt "echo hi > rn-arg.txt")
      assert "containers-run runs a subdataset image by its prefixed name" "[ $RNRUN -eq 0 ]"
      git -C "$RNSUP" show -s --format=%B HEAD > "$WORKDIR/rn-run.txt"
      assert_grep "the run commit records the ReproNim image" "arg-test\.simg" "$WORKDIR/rn-run.txt"
    fi
  fi
fi

# =========================================================== bids validation (bids-cli toolbox)
echo; echo "## bids (validator presence check; validation gated on an installed validator)"
# The bids doer is an agent prompt, so this asserts the deterministic part: the toolbox's offline
# presence check, and that the skill the check implies actually exists. "unverified" must stay
# distinguishable from "valid" — with no validator installed the question was never asked, and
# reporting that as a pass is the one thing the doer's read-only contract must never do.
VALCHK="$REPO/plugins/bids-cli/scripts/check-validator.sh"
assert "bids-cli provides a bids-validator skill to invoke" \
       "[ -f '$REPO/plugins/bids-cli/skills/bids-validator/SKILL.md' ]"
VRC=$(rc_of bash "$VALCHK")
assert "validator check answers available (0) or unavailable (1)" "[ $VRC -eq 0 ] || [ $VRC -eq 1 ]"
bash "$VALCHK" > "$WORKDIR/bids-validator-check.txt" 2>&1 || true
assert_grep "validator check names the tool it checked" "^tool: bids-validator\$" \
            "$WORKDIR/bids-validator-check.txt"
BVBRC=$(rc_of bash "$VALCHK" --bogus)
assert "an unknown flag is a usage error (exit 2)" "[ $BVBRC -eq 2 ]"
if [ "$VRC" -eq 1 ]; then
  assert_grep "unavailable validator says how to enable one" "^enable: " \
              "$WORKDIR/bids-validator-check.txt"
  # The Python bids_validator package is a filename matcher with no console script. If it is
  # importable and the check still says unavailable, the check is refusing to count it — which is
  # the point: reporting `available` for a capability that cannot validate a dataset would
  # green-light a validation path that does not exist.
  if python3 -c 'import bids_validator' 2>/dev/null; then
    assert_grep "the Python package is not counted as a validator" \
                "not a substitute" "$WORKDIR/bids-validator-check.txt"
  else
    skip "the Python bids_validator package is not installed, so its exclusion is untested here"
  fi
  skip "no BIDS validator installed (deno run -A jsr:@bids/validator, or npm install -g bids-validator, to validate the scaffolded dataset)"
else
  assert_grep "available validator names the distribution found" "^found: " \
              "$WORKDIR/bids-validator-check.txt"
  # The scaffolded dataset is a YODA/BIDS skeleton, so it is not expected to pass — what is asserted
  # is that the validator ran and produced a verdict, not which verdict.
  if command -v bids-validator >/dev/null 2>&1; then
    bids-validator . > "$WORKDIR/bids-validate.txt" 2>&1 || true
  else
    deno run -A jsr:@bids/validator . > "$WORKDIR/bids-validate.txt" 2>&1 || true
  fi
  assert "the validator produced output for the scaffolded dataset" \
         "[ -s '$WORKDIR/bids-validate.txt' ]"
fi

# =========================================================== annotate (data dictionary + backends)
echo; echo "## annotate (data dictionary written uncommitted; backends degrade per tool)"
# The annotate doer is an agent prompt, so this asserts the two deterministic things around it: the
# toolbox's per-backend presence check it runs first, and its write-but-never-commit contract.
# "unavailable" must stay distinguishable from "no term matched" — an uninstalled backend means the
# question was never asked, and reporting that as zero matches is a false negative the user cannot
# see.
BACKENDS="$REPO/plugins/annotate-cli/scripts/check-backends.sh"
ARC=$(rc_of env -u SNOMED_API_KEY -u SNOMED_OWL bash "$BACKENDS" snomed)
assert "snomed backend exits 1 with no terminology source" "[ $ARC -eq 1 ]"
env -u SNOMED_API_KEY -u SNOMED_OWL bash "$BACKENDS" snomed > "$WORKDIR/backend.txt" 2>&1 || true
assert_grep "backend check reports result: unavailable" "^result: unavailable$"      "$WORKDIR/backend.txt"
assert_grep "backend check names what is missing"       "^missing: SNOMED CT source$" "$WORKDIR/backend.txt"
assert_grep "backend check says how to enable it"       "^enable: "                   "$WORKDIR/backend.txt"
SRC=$(rc_of env SNOMED_API_KEY=dsh-sentinel-secret bash "$BACKENDS" snomed)
assert "snomed backend exits 0 with a source configured" "[ $SRC -eq 0 ]"
env SNOMED_API_KEY=dsh-sentinel-secret bash "$BACKENDS" snomed > "$WORKDIR/backend-ok.txt" 2>&1 || true
assert "backend check never prints the credential value" '! grep -q dsh-sentinel-secret "$WORKDIR/backend-ok.txt"'
ABRC=$(rc_of bash "$BACKENDS" figshare)
assert "unknown annotate backend is a usage error (exit 2)" "[ $ABRC -eq 2 ]"

# Every backend the check knows must have a skill behind it. A check reporting `available` for a
# backend with no SKILL.md would hand the doer a green light and no invocation path — the exact
# half-built state the repo treats as worse than an absent capability. Install state is not asserted
# (none of these tools is in environment.yml), the per-backend contract is: it names itself, answers
# 0 or 1 and never crashes, and when unavailable it says how to enable it.
assert "annotate-cli provides an annotate-cli router skill" \
       "[ -f '$REPO/plugins/annotate-cli/skills/annotate-cli/SKILL.md' ]"
for pair in bagel:bagel-cli pynidm:pynidm reproschema:reproschema snomed:snomed-lookup; do
  BK="${pair%%:*}"; SK="${pair##*:}"
  assert "backend $BK has an annotate-cli reference" "[ -f '$REPO/plugins/annotate-cli/skills/annotate-cli/references/$SK.md' ]"
  PRC=$(rc_of bash "$BACKENDS" "$BK")
  assert "backend $BK answers available (0) or unavailable (1)" "[ $PRC -eq 0 ] || [ $PRC -eq 1 ]"
  bash "$BACKENDS" "$BK" > "$WORKDIR/backend-$BK.txt" 2>&1 || true
  assert_grep "backend $BK names itself in its report" "^backend: $BK\$" "$WORKDIR/backend-$BK.txt"
  if [ "$PRC" -eq 1 ]; then
    assert_grep "unavailable $BK says how to enable it" "^enable: " "$WORKDIR/backend-$BK.txt"
  fi
done

# The data dictionary is the always-available half of annotation — no backend, no credential — so it
# is asserted unconditionally. Free-text Description only: a controlled term here would have to come
# from a backend, none is installed, and writing one anyway is exactly the fabrication the doer
# refuses.
python3 - <<'PY'
import csv, json
cols = next(csv.reader(open("participants.tsv"), delimiter="\t"))
spec = {
    "participant_id": {"Description": "Unique participant identifier."},
    "group": {"Description": "Study group assignment.", "Levels": {"A": "Group A", "B": "Group B"}},
    "age": {"Description": "Age at enrolment.", "Units": "years"},
}
json.dump({c: spec[c] for c in cols}, open("participants.json", "w"), indent=2)
PY
cat > "$WORKDIR/check-dict.py" <<'PY'
import csv, json, sys
cols = next(csv.reader(open("participants.tsv"), delimiter="\t"))
d = json.load(open("participants.json"))
if set(cols) != set(d):
    sys.exit(f"dictionary keys {sorted(d)} do not match columns {cols}")
if not all(d[c].get("Description") for c in cols):
    sys.exit("a column has no Description")
if any("Annotations" in d[c] for c in cols):
    sys.exit("an Annotations block appeared with no annotation backend installed")
PY
DRC=$(rc_of python3 "$WORKDIR/check-dict.py")
assert "participants.json describes every column, with no fabricated Annotations block" "[ $DRC -eq 0 ]"
datalad status > "$WORKDIR/annstatus.txt" 2>&1 || true
assert_grep "annotate writes but does not commit (dictionary left untracked)" \
            "untracked.*participants\.json" "$WORKDIR/annstatus.txt"

# Kept for the live bagel check below, which asserts that bagel refuses this unannotated dictionary.
cp participants.tsv "$WORKDIR/unannotated.tsv"; cp participants.json "$WORKDIR/unannotated.json"
rm -f participants.json   # leave the tree as the earlier blocks left it

# =========================================================== live tools (tests/envs/<tool>)
echo; echo "## live tools (the real nipoppy, pynidm, bagel, reproschema, each from its locked env)"
# The toolbox skills were written from documentation. These blocks run the command lines they teach
# against the tool itself, one locked env per tool (bin/test-envs). A missing or stale env skips;
# bagel and reproschema also need DSH_NET=1, because neither can run offline (design D7). Every
# call is under `timeout`, since an unreachable fetch makes reproschema retry rather than fail.
LIVE="$REPO/tests/fixtures/live"
LT=300
net_ready() { [ "${DSH_NET:-}" = 1 ] && return 0; skip "$1 needs network — set DSH_NET=1"; return 1; }

# --- nipoppy: init, track-curation, status (nipoppy-cli; tested against nipoppy 0.4.8). A fresh
# study, not the YODA scaffold: nipoppy owns its layout, and how it nests in a superdataset is
# curate's concern (design D5).
if tool_env_ready nipoppy; then
  NPDS="$WORKDIR/nipoppy-ds"
  rm -rf "$NPDS" "$WORKDIR/np-bundle"   # a reused workdir (tests/e2e-smoke.sh <dir>) may hold a past run
  NIRC=$(rc_of tool_env nipoppy timeout $LT nipoppy init --study "$NPDS")
  assert "nipoppy init exits 0" "[ $NIRC -eq 0 ]"
fi
# Every later step needs the study init made; without it they would abort the whole run under
# set -e rather than fail one assertion.
if [ -n "${NIRC:-}" ] && [ "$NIRC" -ne 0 ]; then
  skip "nipoppy track-curation, status, process --simulate — init failed"
elif [ -n "${NIRC:-}" ]; then
  for f in global_config.json manifest.tsv .nipoppy pipelines tabular logs bids derivatives sourcedata/imaging; do
    assert "nipoppy init wrote $f" "[ -e '$NPDS/$f' ]"
  done
  cp "$LIVE/nipoppy/manifest.tsv" "$NPDS/manifest.tsv"
  NTRC=$(rc_of tool_env nipoppy timeout $LT nipoppy track-curation --study "$NPDS")
  assert "nipoppy track-curation exits 0" "[ $NTRC -eq 0 ]"
  assert_grep "curation status lists the fixture participant" '^01[[:space:]]BL[[:space:]]BL[[:space:]]' \
              "$NPDS/sourcedata/imaging/curation_status.tsv"
  assert "track-curation logged under logs/nipoppy/track_curation/" \
         "ls '$NPDS'/logs/nipoppy/track_curation/*.log >/dev/null 2>&1"
  NSRC=$(rc_of tool_env nipoppy timeout $LT nipoppy status --study "$NPDS")
  assert "nipoppy status exits 0" "[ $NSRC -eq 0 ]"

  # --- nipoppy compute: process --simulate on the template bundle `pipeline create` writes.
  # --simulate still needs apptainer on PATH and a file at the container path, but runs nothing:
  # an empty placeholder .sif satisfies it, and derivatives/ must stay untouched.
  if [ -z "$CR_RUNTIME" ]; then
    skip "nipoppy process --simulate — no apptainer/singularity runtime on PATH"
  else
    tool_env nipoppy timeout $LT nipoppy pipeline create --type processing "$WORKDIR/np-bundle" >/dev/null 2>&1 </dev/null || true
    assert "nipoppy pipeline create wrote a bundle config" '[ -f "$WORKDIR/np-bundle/config.json" ]'
    sed -i 's/"tool name"/"dshtemplate"/' "$WORKDIR/np-bundle/config.json" 2>/dev/null || true
    # Nipoppy 0.4.8 writes `//` comments at the top of invocation.json5, which Boutiques' JSON loader rejects during --simulate.
    [ -f "$WORKDIR/np-bundle/invocation.json5" ] && sed -i '/^\/\//d' "$WORKDIR/np-bundle/invocation.json5" 2>/dev/null || true
    NVRC=$(rc_of tool_env nipoppy timeout $LT nipoppy pipeline validate "$WORKDIR/np-bundle")
    assert "nipoppy pipeline validate accepts the template bundle" "[ $NVRC -eq 0 ]"
    # --skip-container installs the bundle without attempting to pull the placeholder image URI;
    # `pipeline list` is the check that it landed.
    tool_env nipoppy timeout $LT nipoppy pipeline install --study "$NPDS" "$WORKDIR/np-bundle" --skip-container >/dev/null 2>&1 || true
    tool_env nipoppy timeout $LT nipoppy pipeline list --study "$NPDS" > "$WORKDIR/np-list.txt" 2>&1 || true
    assert_grep "the template pipeline is installed" "dshtemplate \(v0\.1\.0\)" "$WORKDIR/np-list.txt"
    mkdir -p "$NPDS/bids/sub-01/ses-BL/anat" "$NPDS/containers"
    python3 "$LIVE/write-nifti.py" "$NPDS/bids/sub-01/ses-BL/anat/sub-01_ses-BL_T1w.nii.gz" || true
    tool_env nipoppy timeout $LT nipoppy track-curation --study "$NPDS" >/dev/null 2>&1 || true
    : > "$NPDS/containers/dshtemplate_v0.1.0.sif"
    { find "$NPDS/derivatives" -type f 2>/dev/null || true; } | sort > "$WORKDIR/np-deriv-before.txt"
    tool_env nipoppy timeout $LT nipoppy process --study "$NPDS" --pipeline dshtemplate \
      --pipeline-version v0.1.0 --participant-id 01 --session-id BL --simulate \
      > "$WORKDIR/np-simulate.txt" 2>&1 </dev/null && NPRC=0 || NPRC=$?
    assert "nipoppy process --simulate exits 0" "[ $NPRC -eq 0 ]"
    assert_grep "simulate ran the one participant-session" "Ran for 1 out of 1" "$WORKDIR/np-simulate.txt"
    { find "$NPDS/derivatives" -type f 2>/dev/null || true; } | sort > "$WORKDIR/np-deriv-after.txt"
    assert "simulate wrote nothing under derivatives/" "cmp -s '$WORKDIR/np-deriv-before.txt' '$WORKDIR/np-deriv-after.txt'"
  fi
fi

# --- pynidm: bidsmri2nidm on a one-subject BIDS tree (annotate-cli pynidm). The participants.json
# sidecar and -no_concepts are both needed: without either it prompts on stdin for every column.
if tool_env_ready pynidm; then
  PYRC=$(rc_of tool_env pynidm bash "$BACKENDS" pynidm)
  assert "check-backends sees pynidm through the env's PATH" "[ $PYRC -eq 0 ]"
  rm -rf "$WORKDIR/nidm-bids" "$WORKDIR/nidm.ttl"
  cp -r "$LIVE/bids" "$WORKDIR/nidm-bids"
  python3 "$LIVE/write-nifti.py" "$WORKDIR/nidm-bids/sub-01/anat/sub-01_T1w.nii.gz"
  tool_env pynidm timeout $LT bidsmri2nidm -d "$WORKDIR/nidm-bids" -o "$WORKDIR/nidm.ttl" -no_concepts \
    > "$WORKDIR/nidm.log" 2>&1 </dev/null && NDRC=0 || NDRC=$?
  assert "bidsmri2nidm exits 0 with stdin closed" "[ $NDRC -eq 0 ]"
  assert "bidsmri2nidm wrote a non-empty Turtle file" '[ -s "$WORKDIR/nidm.ttl" ]'
  assert_grep "the Turtle file records the participant" "sub-01|\"01\"" "$WORKDIR/nidm.ttl"
fi

# --- bagel: pheno on Neurobagel's annotated example, and refusal of an unannotated dictionary
# (annotate-cli bagel-cli). The refusal must be for the right reason: the error names the missing
# annotations, not an option bagel does not have.
# Unlike the others, a bagel already on PATH (a pip install or the neurobagel container wrapper)
# stands in for a missing env, as before the envs existed.
if tool_env_ready bagel bagel && net_ready "bagel pheno"; then
  BGRC=$(rc_of tool_env bagel bash "$BACKENDS" bagel)
  assert "check-backends sees bagel through the env's PATH" "[ $BGRC -eq 0 ]"
  tool_env bagel timeout $LT bagel --version > "$WORKDIR/bagel-version.txt" 2>&1 </dev/null || true
  assert_grep "bagel reports a version" "[0-9]+\.[0-9]+" "$WORKDIR/bagel-version.txt"
  rm -f "$WORKDIR/pheno.jsonld" "$WORKDIR/pheno-bad.jsonld"
  tool_env bagel timeout $LT bagel pheno --pheno "$LIVE/bagel/participants.tsv" \
    --dictionary "$LIVE/bagel/participants.json" --dataset-description "$LIVE/bagel/dataset_description.json" \
    --output "$WORKDIR/pheno.jsonld" > "$WORKDIR/bagel-ok.log" 2>&1 </dev/null && BKRC=0 || BKRC=$?
  assert "bagel pheno exits 0 on the annotated example" "[ $BKRC -eq 0 ]"
  assert "bagel pheno wrote a JSON-LD file" '[ -s "$WORKDIR/pheno.jsonld" ]'
  COLUMNS=200 tool_env bagel timeout $LT bagel pheno --pheno "$WORKDIR/unannotated.tsv" \
    --dictionary "$WORKDIR/unannotated.json" --dataset-description "$LIVE/bagel/dataset_description.json" \
    --output "$WORKDIR/pheno-bad.jsonld" > "$WORKDIR/bagel-bad.log" 2>&1 </dev/null && BBRC=0 || BBRC=$?
  assert "bagel pheno rejects a dictionary with no annotations" "[ $BBRC -ne 0 ]"
  assert_grep "the rejection names the missing annotations" "Neurobagel annotations" "$WORKDIR/bagel-bad.log"
  assert "the rejection is not a usage error" '! grep -q "No such option" "$WORKDIR/bagel-bad.log"'
  assert "no graph file from an unannotated dictionary" '[ ! -e "$WORKDIR/pheno-bad.jsonld" ]'
fi

# --- reproschema: validate a one-item protocol, and reject a wrongly typed value (annotate-cli
# reproschema). The models have no required fields, so a dropped field still conforms; a value of
# the wrong type is what validation actually catches.
if tool_env_ready reproschema && net_ready "reproschema validate"; then
  RSRC=$(rc_of tool_env reproschema bash "$BACKENDS" reproschema)
  assert "check-backends sees reproschema through the env's PATH" "[ $RSRC -eq 0 ]"
  rm -rf "$WORKDIR/rs-ok" "$WORKDIR/rs-bad"
  cp -r "$LIVE/reproschema" "$WORKDIR/rs-ok"
  RVRC=$(cd "$WORKDIR/rs-ok" && rc_of tool_env reproschema timeout $LT reproschema validate data)
  # 124 is the timeout firing: a hang (an unreachable context fetch, or an @id mismatch leaving the
  # local server up), not a verdict on the fixture.
  assert "reproschema validate finishes within ${LT}s (124 = hung)" "[ $RVRC -ne 124 ]"
  assert "reproschema validate accepts the fixture protocol" "[ $RVRC -eq 0 ]"
  cp -r "$LIVE/reproschema" "$WORKDIR/rs-bad"
  python3 - "$WORKDIR/rs-bad/data/activities/items/item1.jsonld" <<'PY'
import json, sys
d = json.load(open(sys.argv[1])); d["responseOptions"]["minValue"] = {"not": "a number"}
json.dump(d, open(sys.argv[1], "w"))
PY
  (cd "$WORKDIR/rs-bad" && tool_env reproschema timeout $LT reproschema validate data) \
    > "$WORKDIR/rs-bad.log" 2>&1 </dev/null && RBRC=0 || RBRC=$?
  assert "reproschema validate rejects a wrongly typed value" "[ $RBRC -ne 0 ] && [ $RBRC -ne 124 ]"
  assert_grep "the rejection names the mistyped field" "minValue" "$WORKDIR/rs-bad.log"
fi

# --- con-duct: resource telemetry inside datalad run + datalad rerun (duct-run-telemetry; tested
# against con-duct 0.22.0). JSON logs stay in git; captured stdout/stderr are annexed; doubled
# braces let `datalad rerun` write a second, distinct log set.
if tool_env_ready con-duct duct; then
  DUCTDS="$WORKDIR/duct-ds"
  rm -rf "$DUCTDS"
  step "create scratch dataset for duct e2e" datalad -f disabled create -c text2git "$DUCTDS"
  mkdir -p "$DUCTDS/.duct"
  cat > "$DUCTDS/.duct/.gitattributes" <<'EOF'
logs/**/*_usage.jsonl annex.largefiles=nothing
logs/**/*_usage.json  annex.largefiles=nothing
logs/**/*_info.json   annex.largefiles=nothing
logs/**/*_stdout      annex.largefiles=anything
logs/**/*_stderr      annex.largefiles=anything
EOF
  step "save .duct/.gitattributes" datalad -C "$DUCTDS" -f disabled save -m "configure duct log storage rules" .duct/.gitattributes
  DUCT_VER=$(tool_env con-duct duct --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+[0-9A-Za-z.+-]*' | tail -n1)
  assert "duct reports a version" '[ -n "$DUCT_VER" ]'
  DUCT_RC=$(rc_of tool_env con-duct datalad -C "$DUCTDS" -f disabled run \
    -m "$(dsh e2e analyze 'duct-wrapped run' "DSH-Binding: datalad-cli/duct@${DUCT_VER}")" \
    -o out.txt -o .duct/logs/e2e \
    "duct -p .duct/logs/e2e/{{datetime}}-{{pid}}_ bash -c 'echo hello-duct; echo payload > out.txt'")
  assert "duct-wrapped datalad run exits 0" "[ $DUCT_RC -eq 0 ]"
  DUCT_USAGE=$(ls "$DUCTDS"/.duct/logs/e2e/*_usage.jsonl 2>/dev/null | head -n1 || true)
  DUCT_INFO=$(ls "$DUCTDS"/.duct/logs/e2e/*_info.json 2>/dev/null | head -n1 || true)
  DUCT_STDOUT=$(ls "$DUCTDS"/.duct/logs/e2e/*_stdout 2>/dev/null | head -n1 || true)
  assert "duct wrote a *_usage.jsonl file" '[ -n "$DUCT_USAGE" ]'
  assert "duct wrote a *_info.json file" '[ -n "$DUCT_INFO" ]'
  assert "duct wrote a *_stdout file" '[ -n "$DUCT_STDOUT" ]'
  assert "usage.jsonl is tracked in git (not annexed)" '[ -n "$DUCT_USAGE" ] && [ ! -L "$DUCT_USAGE" ] && git -C "$DUCTDS" ls-files --error-unmatch "${DUCT_USAGE#"$DUCTDS/"}" >/dev/null 2>&1'
  assert "info.json is tracked in git (not annexed)" '[ -n "$DUCT_INFO" ] && [ ! -L "$DUCT_INFO" ] && git -C "$DUCTDS" ls-files --error-unmatch "${DUCT_INFO#"$DUCTDS/"}" >/dev/null 2>&1'
  assert "stdout is annexed" '[ -n "$DUCT_STDOUT" ] && git -C "$DUCTDS" annex lookupkey "${DUCT_STDOUT#"$DUCTDS/"}" >/dev/null 2>&1'
  DUCT_MSG=$(git -C "$DUCTDS" log -1 --format=%B)
  assert "run record lists .duct/logs/e2e as an output" 'printf "%s" "$DUCT_MSG" | grep -q "\.duct/logs/e2e"'
  assert "commit carries DSH-Binding: datalad-cli/duct@<version>" 'printf "%s" "$DUCT_MSG" | grep -q "DSH-Binding: datalad-cli/duct@${DUCT_VER}"'
  DUCT_BEFORE=$(ls "$DUCTDS"/.duct/logs/e2e/*_info.json 2>/dev/null | wc -l)
  sleep 1
  DUCT_RERUN_RC=$(rc_of tool_env con-duct datalad -C "$DUCTDS" -f disabled rerun HEAD)
  assert "datalad rerun of duct-wrapped commit exits 0" "[ $DUCT_RERUN_RC -eq 0 ]"
  DUCT_AFTER=$(ls "$DUCTDS"/.duct/logs/e2e/*_info.json 2>/dev/null | wc -l)
  assert "datalad rerun wrote a second distinct duct log set" '[ "$DUCT_AFTER" -gt "$DUCT_BEFORE" ]'
fi

# --- heudiconv: two-pass inspection + ReproIn conversion under datalad run (repronim-heudiconv;
# tested against heudiconv 1.5.1 + dcm2niix 1.0.20240202). Runs on DSH_DICOM_DIR or, with
# DSH_NET=1, downloads two ReproIn phantom DICOMs (~296 KB) from nipy/heudiconv v1.5.1.
HC_CHECK="$REPO/plugins/heudiconv-cli/scripts/check-heudiconv.sh"
assert "heudiconv-cli provides a heudiconv-cli router skill" \
       "[ -f '$REPO/plugins/heudiconv-cli/skills/heudiconv-cli/SKILL.md' ]"
for HP in inspect heuristic convert; do
  assert "heudiconv-cli provides a $HP pass reference" \
         "[ -f '$REPO/plugins/heudiconv-cli/skills/heudiconv-cli/references/$HP.md' ]"
done
if tool_env_ready heudiconv heudiconv; then
  if ! command -v dcm2niix >/dev/null 2>&1; then
    skip "heudiconv live — dcm2niix not on PATH"
  elif [ -z "${DSH_DICOM_DIR:-}" ] && [ "${DSH_NET:-}" != 1 ]; then
    skip "heudiconv live — set DSH_DICOM_DIR=<dir> or DSH_NET=1"
  else
    HCRC=$(rc_of tool_env heudiconv bash "$HC_CHECK")
    assert "check-heudiconv sees heudiconv and dcm2niix" "[ $HCRC -eq 0 ]"
    HC_VER=$({ tool_env heudiconv heudiconv --version 2>/dev/null || true; } | grep -oE '[0-9]+\.[0-9]+[0-9A-Za-z.+-]*' | tail -n1)
    DCM_VER=$({ dcm2niix -v 2>&1 || true; } | grep -oE 'v?[0-9]+\.[0-9]+\.[0-9A-Za-z.-]*' | tail -n1)
    DCM_VER=${DCM_VER#v}
    HCDS="$WORKDIR/heudiconv-ds"
    HCSCRATCH="$WORKDIR/heudiconv-pass1"
    rm -rf "$HCDS" "$HCSCRATCH"
    mkdir -p "$HCSCRATCH"
    step "create scratch dataset for heudiconv e2e" datalad -f disabled create -c text2git "$HCDS"
    mkdir -p "$HCDS/inputs/dicom"
    if [ -n "${DSH_DICOM_DIR:-}" ]; then
      cp -r "$DSH_DICOM_DIR"/. "$HCDS/inputs/dicom/"
      step "save local DICOM fixtures" datalad -C "$HCDS" -f disabled save -m "add local DICOM fixtures" inputs/dicom
      HC_MODE=local
    else
      step "download ReproIn scout DICOM" datalad -C "$HCDS" -f disabled download-url \
        -m "fetch ReproIn phantom scout DICOM (heudiconv v1.5.1)" \
        -O inputs/dicom/0001.dcm \
        "https://raw.githubusercontent.com/nipy/heudiconv/v1.5.1/heudiconv/tests/data/01-anat-scout/0001.dcm"
      step "download ReproIn fmap DICOM" datalad -C "$HCDS" -f disabled download-url \
        -m "fetch ReproIn phantom fmap DICOM (heudiconv v1.5.1)" \
        -O inputs/dicom/fmap.dcm \
        "https://raw.githubusercontent.com/nipy/heudiconv/v1.5.1/heudiconv/tests/data/01-fmap_acq-3mm/1.3.12.2.1107.5.2.43.66112.2016101409263663466202201.dcm"
      HC_MODE=reproin
    fi
    # Pre-existing dataset_description.json should survive (no --overwrite)
    printf '{"Name":"heudiconv-e2e","BIDSVersion":"1.9.0"}\n' > "$HCDS/dataset_description.json"
    printf '.heudiconv/** annex.largefiles=anything\n' >> "$HCDS/.gitattributes"
    step "save dataset_description.json and .heudiconv annex rule" datalad -C "$HCDS" -f disabled save \
      -m "prepare BIDS header and annex .heudiconv/" dataset_description.json .gitattributes
    HC_STATUS_BEFORE=$(git -C "$HCDS" status --porcelain)
    # Pass 1 into scratch outside dataset
    if [ "$HC_MODE" = reproin ]; then
      HCP1_RC=$(rc_of tool_env heudiconv timeout $LT heudiconv --files "$HCDS/inputs/dicom" \
        -s phantom1sid1 -ss localizer -f convertall -c none -o "$HCSCRATCH")
    else
      HCP1_RC=$(rc_of tool_env heudiconv timeout $LT heudiconv --files "$HCDS/inputs/dicom" \
        -s 01 -f convertall -c none -o "$HCSCRATCH")
    fi
    assert "heudiconv first pass (-c none) exits 0" "[ $HCP1_RC -eq 0 ]"
    HC_INFO=$(find "$HCSCRATCH/.heudiconv" -name 'dicominfo*.tsv' 2>/dev/null | head -n1 || true)
    assert "first pass wrote a dicominfo table in scratch" '[ -s "$HC_INFO" ]'
    assert "first pass left the dataset tree unchanged" '[ "$(git -C "$HCDS" status --porcelain)" = "$HC_STATUS_BEFORE" ]'
    if [ "$HC_MODE" = reproin ]; then
      assert_grep "dicominfo lists anat-scout series" "anat-scout" "$HC_INFO"
      assert_grep "dicominfo lists fmap_acq-3mm series" "fmap_acq-3mm" "$HC_INFO"
      # ReproIn check passes on the phantom table and fails when one protocol name is altered
      reproin_check() {
        python3 - "$1" <<'PY'
import csv, re, sys
pat = re.compile(r'^(?:[^:]+:)?(?:WIP )?(?:anat|func|fmap|dwi)(?:-[A-Za-z0-9]+|_[a-z]+-[A-Za-z0-9]+)')
with open(sys.argv[1], newline='') as fh:
    rows = [r for r in csv.DictReader(fh, delimiter='\t') if r.get('is_derived') != 'True']
sys.exit(0 if rows and all(pat.match(r.get('protocol_name', '')) for r in rows) else 1)
PY
      }
      assert "ReproIn check passes on phantom dicominfo" 'reproin_check "$HC_INFO"'
      sed 's/fmap_acq-3mm/t1_mprage_sag/g' "$HC_INFO" > "$WORKDIR/dicominfo-altered.tsv"
      assert "ReproIn check fails when one protocol name is non-ReproIn" '! reproin_check "$WORKDIR/dicominfo-altered.tsv"'
      HCP2_RC=$(rc_of tool_env heudiconv datalad -C "$HCDS" -f disabled run \
        -m "$(dsh raw-to-bids curate 'convert phantom DICOMs with ReproIn' "DSH-Binding: heudiconv/heudiconv@${HC_VER}" "DSH-Binding: heudiconv/dcm2niix@${DCM_VER}")" \
        -i inputs/dicom -o sub-phantom1sid1 -o .heudiconv -o sourcedata -o dataset_description.json -o participants.tsv -o participants.json -o CHANGES -o README -o scans.json -o .bidsignore \
        "heudiconv --files inputs/dicom -f reproin -c dcm2niix -b -l '' -o .")
      assert "heudiconv second pass under datalad run exits 0" "[ $HCP2_RC -eq 0 ]"
      assert "second pass wrote NIfTI under sub-phantom1sid1/" 'find "$HCDS/sub-phantom1sid1" -name "*.nii.gz" | grep -q .'
      assert "second pass wrote JSON sidecar under sub-phantom1sid1/" 'find "$HCDS/sub-phantom1sid1" -name "*.json" | grep -q .'
      assert "second pass wrote scout tarball under sourcedata/" 'find "$HCDS/sourcedata" -name "*scout*.dicom.tgz" | grep -q .'
      HC_ANN=$(find "$HCDS/.heudiconv" -name 'dicominfo*.tsv' 2>/dev/null | head -n1 || true)
      assert ".heudiconv/ dicominfo is annexed" '[ -n "$HC_ANN" ] && git -C "$HCDS" annex lookupkey "${HC_ANN#"$HCDS/"}" >/dev/null 2>&1'
      assert_grep "pre-existing dataset_description.json survived" '"heudiconv-e2e"' "$HCDS/dataset_description.json"
      HC_MSG=$(git -C "$HCDS" log -1 --format=%B)
      assert "run record lists inputs/dicom and outputs" 'printf "%s" "$HC_MSG" | grep -q "inputs/dicom" && printf "%s" "$HC_MSG" | grep -q "sub-phantom1sid1"'
      assert "commit carries both heudiconv and dcm2niix DSH-Binding lines" 'printf "%s" "$HC_MSG" | grep -q "DSH-Binding: heudiconv/heudiconv@${HC_VER}" && printf "%s" "$HC_MSG" | grep -q "DSH-Binding: heudiconv/dcm2niix@${DCM_VER}"'
    else
      HCP2_RC=$(rc_of tool_env heudiconv datalad -C "$HCDS" -f disabled run \
        -m "$(dsh raw-to-bids curate 'convert local DICOMs with HeuDiConv' "DSH-Binding: heudiconv/heudiconv@${HC_VER}" "DSH-Binding: heudiconv/dcm2niix@${DCM_VER}")" \
        -i inputs/dicom -o sub-01 -o .heudiconv -o dataset_description.json -o participants.tsv -o participants.json -o CHANGES -o README -o .bidsignore \
        "heudiconv --files inputs/dicom -s 01 -f convertall -c dcm2niix -b -l '' -o .")
      assert "heudiconv local conversion under datalad run exits 0" "[ $HCP2_RC -eq 0 ]"
      assert "local conversion produced a sub-* NIfTI" 'find "$HCDS" -path "*/sub-*/*.nii.gz" | grep -q .'
    fi
  fi
fi

# =========================================================== summary
echo; echo "==================================================="
echo "e2e-smoke: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
echo "OK — STAMPED S/T/A/M/D loop verified (P/E via datalad run + containers-run image-capture when gated deps present)"
