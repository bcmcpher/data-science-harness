---
name: annotate-cli
description: >
  Enriches neuroimaging datasets with machine-readable controlled-term metadata across four
  annotation backends: Neurobagel (bagel-cli) validation and graph generation, PyNIDM (csv2nidm,
  bidsmri2nidm, query), ReproSchema instrument validation and REDCap conversion, and licensed SNOMED
  CT concept lookup. Trigger on "annotate for Neurobagel", "bagel pheno", "build a Neurobagel
  graph", "validate my data dictionary", "nidm", "pynidm", "csv2nidm", "bidsmri2nidm",
  "reproschema", "redcap2reproschema", "snomed", "clinical code", "check annotation coverage", or
  /annotate-cli. Runs scripts/check-backends.sh per backend and routes to internal references while
  holding the never-recall-a-term rule and degrading per backend rather than per request.
argument-hint: '<bagel-cli|pynidm|reproschema|snomed-lookup> [subcommand] [options]'
user-invocable: true
disable-model-invocation: false
allowed-tools: Read, Bash, Grep, Glob
---

# Skill: annotate-cli

One context-driven router for the annotation toolbox. Most backends here **validate or convert**
terms you already have; almost none look up new ones. Never recall a term identifier from memory.

## Validation vs. lookup (read first)

| Backend | What it can do | Lookup capability | Reference |
|---|---|---|---|
| **Neurobagel** (`bagel-cli`) | Validate `participants.json` annotations; convert to JSONLD (`pheno`, `bids`, `derivatives`) | None — validator & converter only (`pheno` needs network) | `${CLAUDE_PLUGIN_ROOT}/skills/annotate-cli/references/bagel-cli.md` |
| **NIDM** (`pynidm`) | Convert BIDS/tabular to NIDM (`-json_map -no_concepts`) and query NIDM | Interactive only (`INTERLEX_API_KEY` + human at prompt; hand off) | `${CLAUDE_PLUGIN_ROOT}/skills/annotate-cli/references/pynidm.md` |
| **ReproSchema** (`reproschema`) | Validate instrument JSON-LD schemas; convert to/from REDCap dictionaries | None — no vocabulary; content comes from library, user, or REDCap | `${CLAUDE_PLUGIN_ROOT}/skills/annotate-cli/references/reproschema.md` |
| **SNOMED CT** (`snomed-lookup`) | Search configured licensed API (`SNOMED_API_KEY`) or local release (`SNOMED_OWL`) | **Only** automated lookup backend; **only** backend that sends query text off-machine | `${CLAUDE_PLUGIN_ROOT}/skills/annotate-cli/references/snomed-lookup.md` |

Every column/variable ends in one of three distinct states: **annotated** (validated by a tool,
naming source), **unannotated** (free-text only, stating why), or **unavailable** (backend missing
or unconfigured — never reported as zero matches).

## Step 1: Check backend availability offline (per backend)

Run the offline check for each backend the request needs:

```bash
bash ${CLAUDE_PLUGIN_ROOT}/scripts/check-backends.sh <bagel|pynidm|reproschema|snomed>
```

Exit 0 means available; exit 1 prints `result: unavailable` with `enable:`. **Degrade per backend,
never per request**: record any unavailable backend with its hint and continue with the backends
that are available.

## Step 2: Load the matching backend reference

Route by requested backend/task using the table above and follow that reference's steps completely.

## Constraints (held across every backend)

- **Never invent or recall a term identifier** (SNOMED concept ID, Neurobagel `TermURL`, ILX/NIDM
  URI) or questionnaire item text/response codes. Every identifier must come from a queried tool, a
  mapping file, or the user in this session.
- **Never report `unavailable`, `no match`, and `failed` as the same outcome.**
- **Never hand-write JSONLD, Turtle, or ReproSchema JSON-LD** that an unavailable converter would
  have emitted.
- **Never launch interactive `pynidm` prompts in a non-interactive shell** (close stdin with
  `</dev/null`; hand interactive resolution to the user), and **always run `reproschema` under
  `timeout`**.
- **Never print `SNOMED_API_KEY` or `INTERLEX_API_KEY`** and **never send participant rows** to any
  terminology API (column names, descriptions, and level labels only).
- **Never edit `participants.tsv` or commit.** Leave written metadata uncommitted for the planner's
  `datalad save`.
