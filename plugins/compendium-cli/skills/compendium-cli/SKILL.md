---
name: compendium-cli
description: >
  Scaffolds and builds living research compendia and Paper2Agent-style agent bundles: MyST
  executable articles and preprints (mystmd), Jupyter Book v1/v2 builds, declarative repo2data
  fetches constructed as datalad run commands, and MCP agent-bundle scaffolding verified with the
  harness's own lint. Trigger on "myst", "mystmd", "myst build", "executable article", "NeuroLibre",
  "jupyter book", "jupyter-book build", "repo2data", "data_requirement.json", "scaffold the MCP
  server", "emit the agent bundle", "Paper2Agent bundle", or /compendium-cli. Runs
  scripts/check-tools.sh first and routes by job to internal references while enforcing warning,
  provenance, and lint gates.
argument-hint: '<myst|jupyter-book|repo2data|mcp-scaffold> [subcommand] [options]'
user-invocable: true
disable-model-invocation: false
allowed-tools: Read, Bash, Grep, Glob
---

# Skill: compendium-cli

One context-driven router for the compendium toolbox. Every job below distinguishes between
"it compiled / fetched / emitted" and "it is reproducible / provenanced / verified."

## Step 1: Check tools offline

Before scaffolding or building, run the offline tool check for the job needed:

```bash
bash ${CLAUDE_PLUGIN_ROOT}/scripts/check-tools.sh <myst|jupyter-book|repo2data|mcp-scaffold> [--project <dir>]
```

For `myst`, pass `--project <dir>` explicitly so a project-local `node_modules/.bin/myst` is found
and invoked by the exact path `found:` reports. On exit 1, report `unavailable` with the gate's
`missing:` and `enable:` lines and stop.

## Step 2: Classify the job and load its reference

| Job | When to route here | Reference |
|---|---|---|
| **MyST article / preprint** | Scaffold (`myst init`), build (`--html` / `--pdf` / `--strict`), or preview handoff for a `myst.yml` project | `${CLAUDE_PLUGIN_ROOT}/skills/compendium-cli/references/myst.md` |
| **Jupyter Book** | Build a Jupyter Book — detects v2 (`myst.yml`) vs v1 (`_config.yml` + `_toc.yml`) and reports notebook execution failures | `${CLAUDE_PLUGIN_ROOT}/skills/compendium-cli/references/jupyter-book.md` |
| **repo2data fetch** | Read `data_requirement.json`, check DataLad tracking, and construct a fetch command for the planner's `datalad run` | `${CLAUDE_PLUGIN_ROOT}/skills/compendium-cli/references/repo2data.md` |
| **MCP agent bundle** | Emit a mini-marketplace plugin + MCP server + reproduction tests (`references/example-agent-bundle/`) and verify with `tests/lint-plugins.py` | `${CLAUDE_PLUGIN_ROOT}/skills/compendium-cli/references/mcp-scaffold.md` |

## Constraints (held across every job)

- **Never treat exit 0 alone as clean.** Report MyST warnings (unresolved references, missing
  figures) and Jupyter Book notebook execution tracebacks (`partial`, not `built`).
- **Never claim reproducibility or invent citations/parameters/URLs.** Figure provenance and
  container pinning belong to the compendium doer; parameters come from real argument parsers;
  missing `data_requirement.json` or mismatched Jupyter Book v1/v2 versions are refusals.
- **Never run `myst start`** (blocks forever; hand to the user) and **never execute `repo2data`
  directly** (return `run_via: datalad-run` for the planner, or route already-tracked paths to
  `datalad get`).
- **Never report an agent bundle as harness-format compliant unless `tests/lint-plugins.py` actually
  ran with zero errors**, and never emit a tool without a recorded run and a reproduction test.
- **Never commit or edit article prose / analysis outputs.** The planner owns `datalad save` and
  `datalad run`.
