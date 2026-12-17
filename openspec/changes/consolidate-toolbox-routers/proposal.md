## Why

`datalad-cli` and `nipoppy-cli` now use a single context-driven router skill per capability
(`datalad` → 19 verb references; `nipoppy-cli` → 4 topic references), matching the current
best-practice pattern for tool-scoped plugins. The remaining six multi-skill toolboxes still expose
one top-level skill per sub-job or backend — 21 skills across 6 plugins:

- `containers-cli`: 5 skills (`dockerfile`, `neurodocker`, `repronim-containers`, `oci-build`, `apptainer`)
- `annotate-cli`: 4 skills (`bagel-cli`, `pynidm`, `reproschema`, `snomed-lookup`)
- `compendium-cli`: 4 skills (`myst`, `jupyter-book`, `repo2data`, `mcp-scaffold`)
- `archive-cli`: 3 skills (`zenodo`, `osf`, `datacite`)
- `heudiconv-cli`: 3 skills (`heudiconv-inspect`, `heudiconv-heuristic`, `heudiconv-convert`)
- `liab-cli`: 2 skills (`pyinfra`, `forgejo`)

Every extra top-level toolbox skill adds always-loaded frontmatter tokens (`cost` probe's
`context_overhead`) and creates routing distractors competing against the 37 workflow planners
(`routing` probe). Normalizing all nine capability toolboxes to **one router skill per toolbox**
drops toolbox skills from 24 to 9 (total skills 61 → 46) before quantitative `wikiskill` runs.

## What Changes

- **Consolidate each of the six multi-skill `*-cli` toolboxes into one router skill** that runs its
  existing offline gate/check script first, inspects request context/state, and routes to internal
  `skills/<router>/references/<topic>.md` files:
  - `containers-cli` → `containers-cli` router + `references/{dockerfile,neurodocker,repronim-containers,oci-build,apptainer}.md`
  - `annotate-cli` → `annotate-cli` router + `references/{bagel-cli,pynidm,reproschema,snomed-lookup}.md`
  - `compendium-cli` → `compendium-cli` router + `references/{myst,jupyter-book,repo2data,mcp-scaffold}.md`
  - `archive-cli` → `archive-cli` router + `references/{zenodo,osf,datacite}.md`
  - `heudiconv-cli` → `heudiconv-cli` router + `references/{inspect,heuristic,convert}.md`
  - `liab-cli` → `liab-cli` router + `references/{pyinfra,forgejo}.md`
- **Preserve every refusal, pin, and safety rule** unchanged inside the router and its references;
  keep every existing `scripts/check-*.sh` gate script in place.
- **Update the six paired doer agents** (`containers-doer`, `annotate-doer`, `compendium-doer`,
  `archive-doer`, `heudiconv-doer`, `liab-doer`) to point at their single router skill and its
  topic references.
- **Update `tests/e2e-smoke.sh`** skill-presence checks to assert the router skill + per-backend/job
  reference files, and update counts in `README.md`, `.claude-plugin/marketplace.json`,
  `docs/motivation.md`, `docs/funding/catalyst-fit.md`, and `paper/main.md`.

**Not in this change:** workflow-plane planner skills (37 unchanged), `datalad-cli`, `nipoppy-cli`,
`bids-cli` (already 1 skill each), or any change to doer delegation targets (`delegates_to` and
`bench/tasks/routing-lifecycle.yaml` remain unchanged).

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `containers`: single `containers-cli` router skill routing to five job references.
- `annotate`: single `annotate-cli` router skill routing to four backend references.
- `compendium`: single `compendium-cli` router skill routing to four build-job references.
- `archive`: single `archive-cli` router skill routing to three archive-backend references.
- `heudiconv`: single `heudiconv-cli` router skill routing to three pass references.
- `liab`: single `liab-cli` router skill routing to two tool references.

## Impact

- Modified plugins: `containers-cli`, `containers`, `annotate-cli`, `annotate`, `compendium-cli`,
  `compendium`, `archive-cli`, `archive`, `heudiconv-cli`, `heudiconv`, `liab-cli`, `liab`.
- Modified tests/docs: `tests/e2e-smoke.sh`, `.claude-plugin/marketplace.json`, `README.md`,
  `docs/motivation.md`, `docs/funding/catalyst-fit.md`, `paper/main.md`.
- Total registered skills: 61 → 46 (37 planner + 9 toolbox; one router skill per capability).
  Plugins (23), agents (9), specs (23), and routing ground truth (`bench/`) stay unchanged.
