---
name: nipoppy-cli
description: >
  Curates and processes neuroimaging datasets with the Nipoppy CLI (0.4.8), from raw DICOMs through
  BIDS conversion (dcm2bids, HeuDiConv) to processing pipelines (fMRIPrep, MRIQC, FreeSurfer) and
  imaging-derived phenotype extraction, locally or on HPC (Slurm or SGE). Trigger on "nipoppy",
  "nipoppy init", "nipoppy status", "track-curation", "track-processing", "reorg", "bidsify",
  "nipoppy process", "extract IDPs", "install nipoppy pipeline", or /nipoppy-cli — or whenever a
  .nipoppy directory, global_config.json, or manifest.tsv is present. Routes by study state and
  request to topic references while enforcing the provenance boundary: dataset-mutating commands
  are constructed, simulated, and returned for the planner's datalad run, never executed live bare.
argument-hint: '<subcommand|request> [--study <root>] [--pipeline <name> --pipeline-version <v>]'
user-invocable: true
disable-model-invocation: false
stamped: [S, T, M, A]
allowed-tools: Read, Bash, Grep, Glob
---

# Skill: nipoppy-cli

One context-driven entry point for the Nipoppy CLI (**0.4.8**). Commands and layout may differ in
other versions — always treat the installed CLI's `-h` output as the source of truth.

## Command classes & provenance boundary (read first)

Every Nipoppy command belongs to one of four classes. The class determines whether you execute it
here or hand it back to the planner:

| Class | Verbs | Handling |
|---|---|---|
| **Query** (read-only) | `-h`, `--version`, `status`, `pipeline list`, `pipeline search` | Run directly. Changes nothing; nothing to save. |
| **Bookkeeping** (derived status) | `track-curation`, `track-processing` | Run directly (creates timestamped backups under `.curation_statuses/` or `.processing_statuses/`), report written files, hand the save back as a checkpoint (`save_via: planner`). |
| **Mutating** (produces data) | `reorg`, `bidsify`, `process`, `extract` | **Never execute live bare.** Construct, preview with `--simulate` (or `--dry-run` for `reorg`), declare `-i` / `-o` paths, and return `run_via: datalad-run` so the planner executes it under `datalad run`. |
| **Setup** (declarations) | `init`, `pipeline install/create/validate/upload` | Run directly (confirm before `pipeline install` — it may pull large images), report created files and `null` `PIPELINE_VARIABLES`, hand the save back (`save_via: planner`). |

If a command does not fit one of these four classes, state which class you think it belongs to and
ask before executing anything that could write.

## Important rules

- **Always get exact syntax from the CLI itself.** Before constructing or running a Nipoppy command
  for the first time in a session, run `<cmd> -h` (e.g. `nipoppy process -h`). Use only flags shown
  there; never rely on older `--dataset` or prior-version syntax when `--study` is what `0.4.8`
  accepts.
- **Stage mutating runs** (`bidsify`, `process`, `extract`):
  1. Preview with `--simulate` on one participant-session (`--participant-id X --session-id Y`).
  2. Hand back a single participant-session live command for the planner's `datalad run`.
  3. Scale to the full cohort after the single subject succeeds.
- **Always pass `--pipeline`, `--pipeline-version`, and `--pipeline-step` explicitly** for
  `bidsify`, `process`, and `extract` — omitted version/step silently defaults to latest/first,
  hiding what actually ran from the provenance record.
- **Confirm before:** submitting HPC jobs (`--hpc`), `pipeline install` (large image pulls), any
  `--force` flag, or editing bundle configs (`descriptor`, `invocation`, `tracker`, `hpc`) or
  `code/hpc/job_script_template.sh`.
- **`manifest.tsv` is the user's ground truth.** Never add, remove, or rewrite participant rows
  without explicit user confirmation.

## Step 1: Check environment

Run `nipoppy --version`. If `nipoppy` is absent, report it as unavailable and stop (do not install
silently). For containerized runs (`bidsify`, `process`, `extract`), also check the configured
container runtime (`apptainer --version` / `docker --version`) and that the pipeline's image file
exists before constructing a command.

## Step 2: Inspect study state (read-only)

Find the study root (`<root>`: the directory containing `.nipoppy/`):
- **Existing study:** inspect `global_config.json` (especially any `null` `PIPELINE_VARIABLES`),
  `manifest.tsv`, `pipelines/{bidsification,processing,extraction}/`,
  `sourcedata/imaging/curation_status.tsv`, `derivatives/processing_status.tsv`, and run
  `nipoppy status --study <root>` and `nipoppy pipeline list --study <root>`.
- **No study yet:** load `${CLAUDE_PLUGIN_ROOT}/skills/nipoppy-cli/references/study-setup.md`.

Study layout (`nipoppy init --study <root>` in 0.4.8):

```
<root>/
├── .nipoppy/                  # Marks the study root
├── global_config.json         # Study-wide config, including PIPELINE_VARIABLES & CONTAINER_CONFIG
├── manifest.tsv               # Participants/visits/sessions (user-maintained)
├── code/hpc/                  # HPC job_script_template.sh + scheduler configs
├── containers/                # Container images (.sif)
├── pipelines/<type>/<name>-<version>/   # Installed pipeline bundles
├── sourcedata/imaging/
│   ├── curation_status.tsv    # symlink -> .curation_statuses/curation_status-*.tsv
│   ├── pre_reorg/             # Raw DICOMs (input to reorg)
│   └── post_reorg/            # sub-<id>/ses-<ses>/ (output of reorg)
├── bids/                      # BIDS data (output of bidsify)
├── derivatives/
│   ├── <name>/<version>/output/
│   └── processing_status.tsv  # symlink -> .processing_statuses/processing_status-*.tsv
├── logs/nipoppy/<cmd>/        # Command logs; pipeline runs under <pipeline>-<version>-<step>/; HPC under logs/hpc/
├── scratch/work/              # Pipeline working directories (leave untracked)
└── tabular/                   # Phenotypic data
```

## Step 3: Load the relevant topic reference

| Topic | Reference |
|---|---|
| `init`, `manifest.tsv`, `global_config.json`, containers (Apptainer/Singularity/Docker) | `${CLAUDE_PLUGIN_ROOT}/skills/nipoppy-cli/references/study-setup.md` |
| Raw DICOMs → BIDS: `reorg`, `bidsify`, `track-curation` | `${CLAUDE_PLUGIN_ROOT}/skills/nipoppy-cli/references/curation.md` |
| Pipelines: `pipeline search/install/list`, `process`, `track-processing`, `extract`, bundle configs | `${CLAUDE_PLUGIN_ROOT}/skills/nipoppy-cli/references/pipelines.md` |
| Running on HPC (`--hpc slurm`/`sge`, job templates, resource configs) | `${CLAUDE_PLUGIN_ROOT}/skills/nipoppy-cli/references/hpc.md` |

## Step 4: Declare inputs/outputs & return structured handoff

- For **mutating** commands, preview with `--simulate` (or `--dry-run`), declare explicit `-i`
  (e.g. `bids`, `global_config.json`, `pipelines/<type>/<name>-<version>`) and `-o` (e.g.
  `derivatives/<name>/<version>`, `logs/nipoppy/<cmd>`) paths, leave `scratch/` untracked, and
  return `run_via: datalad-run` with `result: constructed`.
- For **bookkeeping** writes (`track-curation`, `track-processing`), report both the status symlink
  and its `.curation_statuses/` or `.processing_statuses/` backing directory plus
  `logs/nipoppy/<cmd>` so the planner's `datalad save` does not record a dangling symlink.

## Constraints

- **Never execute `reorg`, `bidsify`, `process`, or `extract` live here.** Preview with
  `--simulate`/`--dry-run` only and hand back `run_via: datalad-run` to the planner.
- **Never commit.** Every `datalad save` and `datalad run` belongs to the planner.
- **Never guess flags or versions.** Check `<cmd> -h` and ask if `--pipeline`, `--pipeline-version`,
  or `--pipeline-step` is unspecified.
- **Never edit `manifest.tsv` silently** or fabricate values for `null` `PIPELINE_VARIABLES`.
- On failure, report the exact log under `<root>/logs/nipoppy/<cmd>/` (or `logs/hpc/`). To debug a
  failed participant-session, suggest `--keep-workdir -v` (keeps `scratch/work/`).
