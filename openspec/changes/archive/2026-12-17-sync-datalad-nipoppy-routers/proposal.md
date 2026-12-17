## Why

1. `plugins/datalad-cli/` missed three DataLad 1.6.2 correctness fixes from sibling
   `my-skills/plugins/datalad-cli` (commits `904013f`, `2daf71b`): `push --data` modes (`auto` and
   `auto-if-wanted` semantics), distinguishing Git siblings from storage special remotes (S3
   `git annex initremote` and `datalad create-sibling-webdav` via `datalad-next`), and counting
   annex copies via `git annex whereis --json`.
2. `plugins/nipoppy-cli/` lagged behind upstream `nipoppy-skills` (Nipoppy 0.4.8): it used four
   separate command-class skills written against 0.4.7 (`--dataset`, `logs/track_curation/`),
   whereas upstream moved to a single context-driven router skill (`nipoppy-cli`) that checks the
   installed CLI and study state and loads topic references (`study-setup`, `curation`,
   `pipelines`, `hpc`), while Nipoppy 0.4.8 switched to `--study` and `logs/nipoppy/<cmd>/`.

## What Changes

- **Backport DataLad 1.6.2 fixes** to `plugins/datalad-cli/skills/datalad/references/verbs/push.md`,
  `plugins/datalad-cli/references/siblings-and-remotes.md`, and
  `plugins/datalad-cli/references/annex-content-states.md`.
- **Rebuild `plugins/nipoppy-cli/` as one router skill (`nipoppy-cli`)** aligned with upstream
  `nipoppy-skills` (0.4.8) and its four topic references (`study-setup.md`, `curation.md`,
  `pipelines.md`, `hpc.md`), while preserving the harness's four command classes and hard
  provenance boundary (mutating commands `reorg`, `bidsify`, `process`, `extract` are constructed
  and simulated, never executed live bare, and returned with `run_via: datalad-run`).
- **Update `nipoppy-doer`, planners, test env, e2e, and docs**: bump `tests/envs/nipoppy` to
  `nipoppy==0.4.8`, update `tests/e2e-smoke.sh` and `raw-to-bids`/`run-pipeline` to `--study` and
  `logs/nipoppy/`, and reconcile skill counts (64 → 61).

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `nipoppy`: replace the four separate command-class skills with one context-driven router skill
  (`nipoppy-cli`) routing to topic references while preserving explicit command-class handling
  rules and agreeing with Nipoppy 0.4.8.

## Impact

- Modified: `plugins/datalad-cli/`, `plugins/nipoppy-cli/`, `plugins/nipoppy/agents/nipoppy-doer.md`,
  `plugins/process/skills/run-pipeline/SKILL.md`, `plugins/curate/skills/raw-to-bids/SKILL.md`,
  `tests/envs/nipoppy/{pyproject.toml,uv.lock}`, `tests/e2e-smoke.sh`, `.claude-plugin/marketplace.json`,
  `README.md`, `docs/motivation.md`, `docs/funding/catalyst-fit.md`, `paper/main.md`.
- Total skills: 64 → 61 (plugins 23, agents 9, specs 23 unchanged).
