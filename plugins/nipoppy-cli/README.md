# nipoppy-cli

Capability-plane toolbox for the [Nipoppy](https://nipoppy.readthedocs.io) CLI (**0.4.8**), aligned
with upstream [`nipoppy-skills`](https://github.com/nipoppy/nipoppy-skills) and adapted for
`data-science-harness`'s DataLad provenance boundary.

## Structure

One context-driven router skill ([`skills/nipoppy-cli/SKILL.md`](skills/nipoppy-cli/SKILL.md)) that:
1. Verifies the installed CLI (`nipoppy --version`) and checks `<cmd> -h` as the source of truth.
2. Inspects the study state (`.nipoppy/`, `global_config.json`, `manifest.tsv`, `pipelines/`, status
   files, `nipoppy status --study <root>`).
3. Routes to one of four topic references under `skills/nipoppy-cli/references/`:
   - `study-setup.md` — `init`, `manifest.tsv`, `global_config.json`, container engines
   - `curation.md` — `pre_reorg`, `track-curation`, `reorg`, `bidsify`
   - `pipelines.md` — `pipeline search/install/list`, `process`, `track-processing`, `extract`, Boutiques bundle customization
   - `hpc.md` — `--hpc slurm|sge`, `HPC_PREAMBLE`, `hpc.json5`, Jinja job script templates
4. Enforces the four command classes (**query**, **bookkeeping**, **mutating**, **setup**): mutating
   commands (`reorg`, `bidsify`, `process`, `extract`) are constructed, previewed with `--simulate`
   (or `--dry-run`), and returned with `run_via: datalad-run` for the planner — never executed live
   bare.
