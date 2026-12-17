---
name: raw-to-bids
description: >
  Convert raw imaging data (DICOMs) into a BIDS-valid layout with full DataLad provenance, routing
  by dataset layout to the nipoppy doer (for nipoppy datasets) or the heudiconv doer (for YODA or
  non-nipoppy datasets). Trigger on "convert to BIDS", "bidsify", "dcm2bids", "heudiconv", "raw
  DICOMs to BIDS", "organize raw data", "curate the raw imaging". This is the Stage-2 (Curate)
  ingest step — getting raw data *into* the dataset before annotate/process.
plane: workflow
stamped: [S, A, T, P, E]
delegates_to: [nipoppy, heudiconv]
---

# Skill: raw-to-bids

Get raw imaging data into a standardized, **self-contained BIDS** layout so everything downstream
(annotate, process, analyze) has a canonical structure to work from — and do it **provenanced**.
Route by dataset layout:

- **Nipoppy dataset** (`global_config.json` or `config.json` alongside `manifest.tsv`) → delegate to
  the **nipoppy doer**, which constructs and simulates the containerized conversion command, then
  run it yourself under `datalad run` and update curation status.
- **Any other dataset** (e.g. a YODA dataset from `project/new-project` with DICOMs under `inputs/`)
  → delegate to the **heudiconv doer**, which inspects the DICOM headers outside the dataset,
  selects ReproIn or scaffolds a heuristic for user confirmation, and constructs the conversion
  command for you to run under `datalad run`.

You never construct a converter command line yourself; you state the conversion request in words and
run the returned command under `datalad run`.

> Design note: whether routed through nipoppy or HeuDiConv, a bare conversion is never the final
> step — every conversion runs through `datalad run` with explicit inputs, outputs, and all
> `DSH-Binding` lines returned by the doer.

## When to use
- Raw DICOMs need conversion into BIDS in either a nipoppy dataset (`global_config.json`/`config.json`
  + `manifest.tsv`) or a standard YODA/DataLad dataset (e.g. DICOMs under `inputs/`).
- Do NOT use to run a processing pipeline (`process/run-pipeline`), to add descriptive metadata to
  an already-BIDS dataset (`curate/annotate`), or to initialize a project (`project/new-project`).

## Steps
1. **Route by dataset layout** — check whether the dataset root contains `manifest.tsv` alongside
   `global_config.json` (or `config.json`):
   - **Present → Nipoppy route** (follow steps 2a–5a). Even if nipoppy's configured converter is
     HeuDiConv, stay on the nipoppy route so nipoppy's layout and curation status remain intact.
   - **Absent → HeuDiConv route** (follow steps 2b–5b).
   State the chosen route in the final report.

### Nipoppy route
2a. **Confirm readiness** — determine the converter (its pipeline name and version, as configured)
    and any participant and session scope from the user. Raw data must be staged where nipoppy
    expects it (post-reorg); if not, direct the user to nipoppy `reorg` first.
3a. **Validate + construct (nipoppy doer)** — delegate:
    > "Validate this nipoppy dataset (global_config.json, manifest.tsv, Linux+Apptainer, converter
    > version matches a pulled image). Construct the bidsify command for converter <X> at version
    > <V>, scoped to participants <P> and sessions <S> if given. Preview it with a simulated run,
    > and return the exact command plus the inputs it reads (sourcedata/post-reorg) and outputs it
    > writes (`bids/`)."

    Always name the converter and its version. Never ask for a live run; the preview is the doer's
    only execution. If it returns `result: failed`, relay the fix and stop.
4a. **Ensure a clean tree and run with provenance** — check `datalad status` (resolve any dirty
    state via `analyze/checkpoint` or `datalad save` first), then execute the returned command
    yourself with exactly one `-m` carrying the doer's `binding`:
    ```bash
    datalad run -m "$(printf 'bidsify <converter> on <scope>\n\nDSH-Op: raw-to-bids\nDSH-Stage: curate\nDSH-Binding: <binding from step 3a>')" \
      -i <inputs from step 3a> -o <outputs from step 3a, e.g. bids/> "<the returned command>"
    ```
    On failure, relay the error and the nipoppy log path; nothing was committed. Stop.
5a. **Update curation status and save** — after success, ask the **nipoppy doer** to update
    curation status in `sourcedata/imaging/curation_status.tsv`, then save what it wrote yourself,
    naming the converter, version, and scope and carrying `DSH-Binding`:
    ```bash
    datalad save -m "$(printf 'track-curation: post-bidsify <converter> <version> on <scope>\n\nDSH-Op: raw-to-bids\nDSH-Stage: curate\nDSH-Binding: <binding from step 3a>')" \
      sourcedata/imaging/curation_status.tsv sourcedata/imaging/.curation_statuses logs/nipoppy/track_curation
    ```
    `curation_status.tsv` is a symlink to a timestamped copy in `.curation_statuses/`; save both,
    or the commit records a dangling link.

### HeuDiConv route
2b. **Locate DICOM source and fetch annexed content** — confirm the DICOM source path (e.g.
    `inputs/dicom/`), subject, and optional session from the user. If the DICOMs are annexed and
    not locally present, retrieve them first with `datalad get <dicom-source>`.
3b. **Inspect and select/scaffold heuristic (heudiconv doer)** — delegate in words:
    > "Inspect the DICOM series at `<dicom-source>` (subject `<S>`, session `<SS>` if given),
    > check whether they follow ReproIn naming, and either select ReproIn with the series-to-BIDS
    > mapping or scaffold a custom heuristic under `code/heuristics/`."

    - If the doer returns `result: failed` (missing tool or missing annexed content), relay the fix
      and stop.
    - **If `result: needs-confirmation`** (a custom heuristic was scaffolded): show the series
      table, proposed BIDS targets, and any unplaced series to the user; wait for confirmation or
      edits; then save the confirmed heuristic yourself before requesting the conversion command:
      ```bash
      datalad save -m "$(printf 'add conversion heuristic <name>\n\nDSH-Op: raw-to-bids\nDSH-Stage: curate')" code/heuristics/<name>.py
      ```
      Then delegate again to the **heudiconv doer** asking for the second-pass conversion command
      using the saved heuristic path.
    - **If `result: constructed`** (ReproIn matched): show the series table with target BIDS names
      to the user before running.
4b. **Prepare `.gitattributes` and ensure a clean tree** — if the doer notes that `.heudiconv/**`
    is not yet annexed in `.gitattributes`, append `.heudiconv/** annex.largefiles=anything` to
    `.gitattributes` and save it (`datalad save`) before conversion so patient-identifier tables
    are annexed rather than stored as git blobs. Confirm `datalad status` is clean.
5b. **Run with provenance** — execute the returned command yourself under `datalad run`, with the
    doer's declared inputs (including any saved custom heuristic), outputs, and **both**
    `DSH-Binding` lines returned by the doer (heudiconv and dcm2niix):
    ```bash
    datalad run -m "$(printf 'convert DICOMs to BIDS (<heuristic>) on <scope>\n\nDSH-Op: raw-to-bids\nDSH-Stage: curate\nDSH-Binding: <heudiconv binding>\nDSH-Binding: <dcm2niix binding>')" \
      -i <inputs from step 3b> -o <outputs from step 3b> "<the returned command>"
    ```
    Use exactly one `-m`. On failure, relay the error; nothing was committed. Stop. On this route
    there is no nipoppy curation-status file — the run commit is the record.

### Finish (both routes)
6. **Report** — the route taken (nipoppy or HeuDiConv), converter/heuristic and scope, the
   provenance commit, the BIDS outputs, and the next steps: `govern/qc-review` (BIDS validation via
   the `bids` doer), `curate/annotate` to enrich metadata, or `process/run-pipeline` to preprocess.

## Constraints
- Always execute the converter under `datalad run` yourself — never let a dataset-mutating
  conversion run bare. Provenance is the point.
- Never quote converter command lines (nipoppy, HeuDiConv, or dcm2niix) — state the intent in
  words to the routed doer and execute what it returns.
- Require a meaningful `-m` message naming the converter/heuristic and scope; never a placeholder,
  and never more than one `-m`.
- Declare inputs/outputs from the routed doer's report — do not invent paths; on the HeuDiConv
  route, any saved custom heuristic must be listed as a declared input.
- Do not hand-edit `manifest.tsv` on the nipoppy route; do not bypass nipoppy's layout when
  `manifest.tsv` and `global_config.json`/`config.json` are present.
- Keep `project.yaml` schema-valid; record activity in the commit's `DSH-*` lines, never in
  `project.yaml` `log`.
