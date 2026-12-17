---
name: heudiconv-convert
description: >
  Construct HeuDiConv's second-pass DICOM-to-BIDS conversion command with declared inputs, outputs,
  .heudiconv/ annex storage rules, and heudiconv/dcm2niix bindings, and hand it back to the planner
  for datalad run. Trigger on "construct heudiconv command", "build heudiconv conversion", or
  /heudiconv-convert. Do NOT execute the conversion here — the planner runs it under datalad run.
argument-hint: '--files <dicom-path> -f <reproin|code/heuristics/name.py> [-s <subject>] [-ss <session>]'
user-invocable: true
disable-model-invocation: false
stamped: [S, T, A]
allowed-tools: Read, Bash, Grep, Glob
---

# Skill: heudiconv-convert

Construct the second-pass HeuDiConv conversion command, declare its inputs, outputs, and tool
bindings, and hand it back (`run_via: planner`) so the planner executes it under `datalad run`.

**This skill constructs commands only — it never executes a conversion.** Running HeuDiConv bare
writes NIfTI files and metadata without a `datalad run` provenance record.

## Steps

1. **Check tool availability and record both versions.**
   ```bash
   bash plugins/heudiconv-cli/scripts/check-heudiconv.sh
   ```
   If `result: unavailable`, report the missing tool(s) and stop. Record the exact `heudiconv` and
   `dcm2niix` versions from the output for the two bindings:
   - `heudiconv/heudiconv@<version>`
   - `heudiconv/dcm2niix@<version>`

2. **Check the `.heudiconv/` storage rule.** HeuDiConv writes `.heudiconv/<subject>/[ses-<ses>/]info/dicominfo*.tsv`,
   which carries `patient_id`, `patient_age`, and `patient_sex`. In a `text2git` dataset those TSVs
   would be committed as git blobs unless annexed.
   - Check whether `.gitattributes` already has `.heudiconv/** annex.largefiles=anything`.
   - If absent, instruct the planner to add `.heudiconv/** annex.largefiles=anything` to
     `.gitattributes` and run `datalad save` **before** running the conversion command.

3. **Construct the second-pass command** (never pass `--datalad`; never pass `--overwrite` unless
   the user explicitly requested overwriting existing outputs):
   - With `--files` (default):
     ```bash
     heudiconv --files <dicom-source> -f <reproin|code/heuristics/<name>.py> -c dcm2niix -b -l '' -o . [-s <subject>] [-ss <session>]
     ```
     (`-l ''` forces output to land at the dataset root rather than under a Study Description
     subdirectory derived from DICOM headers. When using `-f reproin`, HeuDiConv deduces subject
     and session from DICOM headers if `-s`/`-ss` are omitted.)
   - With a `-d` directory template (only when explicitly requested): double the braces on
     `{subject}` and `{session}` (e.g. `-d 'inputs/dicom/{{subject}}/{{session}}/*.dcm'`) because
     `datalad run` formats single braces in its command string.

4. **Declare inputs and outputs for `datalad run`:**
   - **Inputs (`-i`):**
     - `<dicom-source>` (e.g. `inputs/dicom`)
     - `code/heuristics/<name>.py` (when using a custom heuristic; must already be committed)
   - **Outputs (`-o`):**
     - `sub-<subject>` (or the converted `sub-*` directories)
     - `.heudiconv` (observed in v1.5.1: `.heudiconv/<subject>/ses-<ses>/info/...` under `-b`, or
       `.heudiconv/<subject>/info/...` without a session)
     - `sourcedata` (ReproIn writes DICOM tarballs such as
       `sourcedata/sub-<subject>/ses-<ses>/anat/..._scout.dicom.tgz` and `sourcedata/README`;
       binary `.tgz` files are annexed under `text2git`)
     - Top-level BIDS files HeuDiConv writes or updates: `dataset_description.json`,
       `participants.tsv`, `participants.json`, `CHANGES`, `README`, `scans.json`, `.bidsignore`

5. **Return the structured result** with `command`, `inputs`, `outputs`, `run_via: planner`,
   `binding` (both `heudiconv/heudiconv@<version>` and `heudiconv/dcm2niix@<version>`),
   `gitattributes_needed` (true/false), and `result: constructed`.

## Constraints

- **Never execute the conversion.** Construct and return `run_via: planner`.
- **Never pass `--datalad`.** HeuDiConv's own `--datalad` flag creates nested datasets and commits
  that conflict with the planner's provenance record.
- **Never pass `--overwrite` by default.** Pre-existing `dataset_description.json` and top-level
  BIDS files must be preserved unless the user explicitly requests overwriting.
- **Always pass `-l ''`** so output lands at the dataset root (`-o .`).
- **Always double braces in `-d` templates** so `datalad run` does not expand `{subject}` /
  `{session}`.
- **Never commit.** Both `.gitattributes` updates and the `datalad run` belong to the planner.
