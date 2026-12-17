---
name: heudiconv-cli
description: >
  Converts raw DICOMs to BIDS in non-Nipoppy datasets via HeuDiConv's three-pass workflow: Pass 1
  inspects DICOM series (-c none -f convertall) into a scratch directory outside the dataset and
  tests ReproIn conformance; Pass 2 selects built-in reproin or scaffolds code/heuristics/<name>.py
  for user confirmation; Pass 3 constructs the second-pass conversion command (-b -c dcm2niix -l ''
  -o .) with declared inputs, outputs, .heudiconv/ annex rules, and heudiconv/dcm2niix bindings for
  the planner's datalad run. Trigger on "heudiconv", "inspect DICOM series", "check ReproIn naming",
  "scaffold a heudiconv heuristic", "convert DICOM to BIDS with heudiconv", or /heudiconv-cli. Runs
  scripts/check-heudiconv.sh first and routes by pass; never executes the conversion or passes
  --datalad.
argument-hint: '<inspect|heuristic|convert> --files <dicom-path> [-f <heuristic>] [-s <subject>] [-ss <session>]'
user-invocable: true
disable-model-invocation: false
stamped: [S, T, M, A]
allowed-tools: Read, Write, Bash, Grep, Glob
---

# Skill: heudiconv-cli

One context-driven router for HeuDiConv DICOM-to-BIDS conversion in non-Nipoppy datasets. The
workflow separates read-only inspection (outside the dataset), heuristic selection/scaffolding, and
second-pass command construction so no unconfirmed heuristic or bare conversion ever mutates a
dataset without `datalad run` provenance.

## Step 1: Check tools offline

Run the offline presence and version check before any pass:

```bash
bash ${CLAUDE_PLUGIN_ROOT}/scripts/check-heudiconv.sh
```

If `result: unavailable`, report the missing tool(s) and `enable:` hint and stop. Record both
versions (`heudiconv` and `dcm2niix`) for the conversion bindings.

## Step 2: Route by pass

Determine which pass the dataset state requires and load the matching reference:

| Pass | When to route here | Reference |
|---|---|---|
| **1. Inspect** | No first-pass `dicominfo` table yet; check local DICOM presence, run `-c none -f convertall` into scratch outside the dataset, test all-or-nothing ReproIn rule | `${CLAUDE_PLUGIN_ROOT}/skills/heudiconv-cli/references/inspect.md` |
| **2. Heuristic** | First-pass series table exists; select `reproin` if every non-derived series parsed, else scaffold `code/heuristics/<name>.py` and stop with `needs-confirmation` | `${CLAUDE_PLUGIN_ROOT}/skills/heudiconv-cli/references/heuristic.md` |
| **3. Convert** | Heuristic is `reproin` or already committed in `code/heuristics/`; check `.gitattributes` for `.heudiconv/**`, construct command + `-i`/`-o` + both bindings, return `run_via: planner` | `${CLAUDE_PLUGIN_ROOT}/skills/heudiconv-cli/references/convert.md` |

## Constraints (held across every pass)

- **Never write into the dataset during Pass 1.** Always pass `-o "$SCRATCH"` outside the dataset
  and remove `$SCRATCH` after reading `dicominfo`.
- **Never run `datalad get` or commit.** Report broken annex symlinks so the planner fetches DICOMs;
  return `save_via: planner` for any heuristic scaffold or `.gitattributes` update.
- **Never select `reproin` on a partial match** and **never construct a conversion command in the
  same turn a new custom heuristic scaffold is written** (wait for confirmation and git save).
- **Never execute Pass 3 directly, never pass `--datalad`, and never pass `--overwrite` by
  default.** Always pass `-l '' -o .` and double braces (`{{subject}}`, `{{session}}`) in any `-d`
  template for `datalad run`.
- **Never validate BIDS here.** BIDS validation belongs to the read-only `bids` doer.
