## Context

Two capability toolboxes already follow the context-driven router pattern:
- `plugins/datalad-cli/skills/datalad/SKILL.md` → `references/verbs/*.md` (19 verb files)
- `plugins/nipoppy-cli/skills/nipoppy-cli/SKILL.md` → `references/*.md` (4 topic files)

`plugins/bids-cli/` already has one skill (`bids-validator`). The remaining six `*-cli` plugins
still register 2–5 separate `SKILL.md` entries each, inflating the top-level skill catalog loaded
into every session without changing any doer delegation boundary.

## Decisions

**D1. Uniform naming: `<plugin-name>` as the router skill directory (`skills/<cap>-cli/SKILL.md`).**
Every consolidated toolbox registers one skill matching its plugin name (`containers-cli`,
`annotate-cli`, `compendium-cli`, `archive-cli`, `heudiconv-cli`, `liab-cli`), paralleling
`nipoppy-cli`. (`datalad` and `bids-validator` keep their established names to avoid breaking
existing user muscle memory.)

**D2. Gate script first, then route by context.** Every router skill's Step 1 runs its plugin's
existing offline gate script (`scripts/check-*.sh`), Step 2 classifies the request/state, and Step 3
loads the exact reference under `${CLAUDE_PLUGIN_ROOT}/skills/<cap>-cli/references/<topic>.md`.
Every job- or backend-specific refusal moves verbatim into its reference file and is summarized in
the router's top-level constraints table so no guardrail is weakened.

**D3. Doers remain unchanged in delegation contract.** Workflow planners still delegate to the same
eight doers (`delegates_to:` unchanged), so `bench/tasks/routing-lifecycle.yaml` and
`paper/figures/two-planes.svg` require zero changes. Only each doer's internal toolbox table updates
to point at `plugins/<cap>-cli/skills/<cap>-cli/SKILL.md` and its `references/` files.

**D4. Clean migration for existing installs.** Users who previously installed the multi-skill
toolboxes can remove obsolete top-level skill copies with `bin/install.sh --prune`.

## Risks / Trade-offs

- [Losing direct `/zenodo` or `/neurodocker` slash triggers] → Users can still invoke
  `/archive-cli zenodo ...` or `/containers-cli neurodocker ...`, and natural-language requests
  continue to route through the workflow planners or the single capability router.
- [`tests/e2e-smoke.sh` asserts per-backend skill directories] → Update those presence checks to
  verify the router `SKILL.md` plus each backend/job `references/<name>.md` file.

## Open Questions

- Should `bids-cli/skills/bids-validator` stay named `bids-validator` (default: yes, already a
  single skill) or rename to `bids-cli` for strict naming symmetry?
