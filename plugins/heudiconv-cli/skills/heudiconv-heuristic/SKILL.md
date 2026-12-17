---
name: heudiconv-heuristic
description: >
  Select HeuDiConv's built-in reproin heuristic when all series follow ReproIn naming, or scaffold a
  versioned custom heuristic at code/heuristics/<name>.py for user confirmation and planner save.
  Trigger on "select heudiconv heuristic", "scaffold a heudiconv heuristic", "write a heuristic from
  dicominfo", or /heudiconv-heuristic. Do NOT trigger to inspect DICOMs (use heudiconv-inspect) or
  to construct the conversion command (use heudiconv-convert).
argument-hint: '<reproin|scaffold> [--name <study-slug>]'
user-invocable: true
disable-model-invocation: false
stamped: [S, M]
allowed-tools: Read, Write, Grep, Glob
---

# Skill: heudiconv-heuristic

Choose HeuDiConv's built-in `reproin` heuristic when inspection confirmed ReproIn naming, or write a
study-specific heuristic scaffold to `code/heuristics/<name>.py` for the user to review and the
planner to save.

## Steps

1. **Require a first-pass series table.** Never author a heuristic from memory or guessed sequence
   names. If `heudiconv-inspect` has not run yet, run it first.

2. **Branch on the inspection verdict:**
   - **ReproIn verdict (`reproin`):**
     - Select the built-in heuristic name `reproin` (no file written to `code/heuristics/`).
     - Return the series table showing each series and the BIDS target name `reproin` will assign
       so the planner can show it to the user before conversion.
   - **Non-ReproIn verdict (`custom-needed`):**
     - Choose a concise slug `<name>` (from the request or study name) and write a Python heuristic
       scaffold to `code/heuristics/<name>.py` (create `code/heuristics/` if needed).
     - Define `create_key(template, outtype=('nii.gz',), annotation_classes=None)` and `infotodict(seqinfo)`
       following HeuDiConv's standard heuristic interface:
       - Add one `create_key(...)` entry and matching `seqinfo` condition for every non-derived
         series whose BIDS datatype and suffix are unambiguous from its protocol/series description
         and dimensions.
       - For any series you cannot place unambiguously, **leave it out of `info`**, add a `# TODO:`
         comment in the scaffold quoting its `series_id`, `protocol_name`, and dimensions, and list
         it explicitly under `unplaced` in the returned report.
       - Never guess a BIDS task, acquisition label, or modality when ambiguous.
     - Return `result: needs-confirmation`, `heuristic: code/heuristics/<name>.py`,
       `save_via: planner`, the proposed series-to-BIDS table, and the list of unplaced series.
     - **Stop here.** Do not construct the conversion command until the user has confirmed or edited
       the heuristic and the planner has saved it to git.

## Constraints

- **Never commit the heuristic.** Hand `save_via: planner` back so the planner commits
  `code/heuristics/<name>.py` under `datalad save` after user confirmation.
- **Never place a heuristic under `.heudiconv/` or inside this plugin.** It is study code and
  belongs under `code/heuristics/` (YODA layout), tracked in git so reruns use the committed file.
- **Never silently drop an unplaced series.** Every unplaced series must be commented in the
  scaffold and named in the report.
- **Never construct the conversion command in the same turn a new scaffold is written.** Wait for
  confirmation and save so the committed heuristic becomes a declared `-i` input.
