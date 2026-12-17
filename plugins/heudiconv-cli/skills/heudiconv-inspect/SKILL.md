---
name: heudiconv-inspect
description: >
  Run HeuDiConv's first pass (-c none -f convertall) into a scratch directory outside the dataset
  to inspect DICOM series headers, read the dicominfo table, and determine whether the series follow
  the ReproIn naming convention. Trigger on "inspect DICOM series", "check ReproIn naming", "run
  heudiconv pass 1", or /heudiconv-inspect. Do NOT trigger to convert DICOMs to NIfTI/BIDS (use
  heudiconv-convert) or to write a heuristic file (use heudiconv-heuristic).
argument-hint: '--files <dicom-path> [-s <subject>] [-ss <session>]'
user-invocable: true
disable-model-invocation: false
stamped: [S, M]
allowed-tools: Read, Bash, Grep, Glob
---

# Skill: heudiconv-inspect

Inspect DICOM headers with HeuDiConv's first pass (`-c none -f convertall`) into a **scratch
directory outside the dataset**, read the resulting `dicominfo` table, and test whether every
non-derived series follows the ReproIn convention.

**Never write into the dataset during inspection.** `dicominfo*.tsv` contains patient identifiers
(`patient_id`, `patient_age`, `patient_sex`). Running the first pass into a scratch directory keeps
raw inspection artifacts out of the dataset working tree and git history.

## Steps

1. **Check tool availability offline.**
   ```bash
   bash plugins/heudiconv-cli/scripts/check-heudiconv.sh
   ```
   If `result: unavailable`, report the missing tool(s) and `enable:` line and stop.

2. **Verify DICOM content is locally present (do not fetch annexed files).** Check that the
   requested DICOM paths are readable regular files or non-broken symlinks. If any DICOM is a
   broken git-annex symlink (content absent), stop and return `result: failed` listing the missing
   paths so the planner can `datalad get` them first.

3. **Run the first pass into a scratch directory outside the dataset.** Scope by `-s <subject>`
   and `-ss <session>` when provided (omit `-ss` if there is no session). Clean up the scratch
   directory after reading `dicominfo`:
   ```bash
   SCRATCH=$(mktemp -d)
   heudiconv --files <dicom-source> \
     [-s <subject>] [-ss <session>] \
     -f convertall -c none \
     -o "$SCRATCH"
   ```
   **Observed in HeuDiConv v1.5.1:**
   - With `-f convertall -c none` (no `-b`), `dicominfo` lands at
     `$SCRATCH/.heudiconv/<subject>/info/dicominfo[_ses-<session>].tsv` (for example,
     `dicominfo_ses-localizer.tsv` when `-ss localizer` is passed, or `dicominfo.tsv` with no
     session).
   - If `-s` is omitted, HeuDiConv derives `<subject>` from the DICOM headers; locate the file with
     `find "$SCRATCH/.heudiconv" -name 'dicominfo*.tsv'`.

4. **Parse `dicominfo` and apply the ReproIn check.** Read `series_id`, `protocol_name`,
   `series_description`, `dim1`–`dim4`, `TR`, `TE`, `series_files`, and `is_derived`.
   - Ignore rows where `is_derived` is `True`.
   - For every remaining (non-derived) series, normalize `protocol_name` by stripping an optional
     leading `<PREFIX>:` and an optional leading `WIP ` (case-sensitive prefix match per ReproIn).
   - A series **parses as ReproIn** when the normalized name starts with one of the recognized
     imaging datatypes `anat`, `func`, `fmap`, or `dwi`, followed immediately by `-<suffix>` or
     `_<entity>-<value>` fields (e.g. `anat-scout_ses-localizer`, `fmap_acq-3mm`,
     `func_task-rest_run-01`, `anat-T1w`).
   - **All-or-nothing rule:** ReproIn is detected **only if every non-derived series** parses as
     ReproIn (and at least one non-derived series exists). If even one non-derived series does not
     parse (e.g. `t1_mprage_sag`), treat the session as **not ReproIn** and hand off to
     `heudiconv-heuristic` to scaffold a custom heuristic.

5. **Remove the scratch directory** (`rm -rf "$SCRATCH"`) and confirm the dataset tree was not
   touched.

6. **Report** the series table (`series_id`, `protocol_name`, `series_files`, `dims`, `is_derived`,
   `reproin_match`, proposed BIDS target) and the ReproIn verdict (`reproin` vs. `custom-needed`).

## Constraints

- **Never write into the dataset during the first pass.** `-o` must always point to a temporary
  directory outside the dataset root.
- **Never run `datalad get`.** Report absent annexed DICOMs to the planner.
- **Never select `reproin` on a partial match.** If any non-derived series fails the ReproIn parse
  rule, report `custom-needed`.
- **Never commit.** Return the inspection summary to the doer/planner.
