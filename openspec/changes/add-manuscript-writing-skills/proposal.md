## Why

`plugins/disseminate/references/writing/` already bundles the five evidence-based manuscript craft
guides (article anatomy, prose craft, reviews and meta-analyses, manuscript reviewing), and
`draft-manuscript` and `reporting-checklist` are grounded in primary sources. However, the four
specialized writing/review skills and the dedicated `manuscript` sub-agent specified in
`docs/writing/SPEC.md` remain unbuilt. Implementing them completes Phase 1 of `docs/roadmap.md`,
gives researchers dedicated workflows for narrative reviews, neuroimaging meta-analyses, peer
reviews, and prose revision, and provides a standing text-only specialist agent that keeps
scientific craft separate from analysis and provenance execution.

## What Changes

- **Add four workflow-plane skills under `plugins/disseminate/skills/`:**
  - `draft-review` — scaffold a thesis-driven narrative/literature review organized by ideas rather
    than paper-by-paper (Baumeister, 2013), tracking search scope, methodological diversity,
    four-conclusion framing, and counterexample passes.
  - `draft-meta-analysis` — structure a systematic review or neuroimaging meta-analysis (CBMA/IBMA)
    around Müller et al. (2018)'s ten simple rules and Kent et al. (2026)'s reproducible tooling
    (NiMARE / Neurosynth Compose / NiMADS), keeping CBMA spatial convergence distinct from effect
    magnitude and requiring pre-registration (`PROSPERO`) and a `PRISMA 2020` flow diagram.
  - `review-manuscript` — produce a constructive, section-organized, numbered peer or internal
    review distinguishing major scientific flaws from minor editorial points, judging revision
    potential, and enforcing COI/confidentiality rules (Drotar et al., 2013; Kazdin, 2013).
  - `polish-prose` — perform a focused two-pass revision (macrostructure before microstructure:
    topic sentences, old→new flow, terminology consistency, claim-vs-proof accuracy) on a selected
    passage without altering results, statistics, citations, or claim strength.
- **Add the `manuscript` sub-agent at `plugins/disseminate/agents/manuscript.md`:**
  - Text-only workflow specialist (`tools: Read, Edit, Write, Grep, Glob`, **no `model:` pin**
    because it edits files) operating in **Author mode** or **Reviewer mode** and loading
    `plugins/disseminate/references/writing/` as standing context.
- **Update `disseminate/reporting-checklist` and `equator-guidelines.md`:**
  - Point neuroimaging meta-analyses at bundled `PRISMA 2020` + `COBIDAS` verbatim checklists, and
    document Müller et al. (2018) Table 1 (`doi:10.1016/j.neubiorev.2017.11.012`) explicitly as an
    unbundled companion (CC BY-NC-ND 4.0 — incompatible with verbatim bundling under CC BY 4.0).
- **Register and test:**
  - Register the four skills and `agents/manuscript.md` in `plugins/disseminate/.claude-plugin/plugin.json`.
  - Add four routing tasks to `bench/tasks/routing-lifecycle.yaml` (42 → 46 tasks).
  - Update counts across `.claude-plugin/marketplace.json`, `README.md`, `docs/motivation.md`,
    `docs/funding/catalyst-fit.md`, `docs/roadmap.md`, `docs/writing/SPEC.md`, and `paper/main.md`
    (46 → 50 skills: 41 planner + 9 toolbox; 9 → 10 agents).

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `disseminate`: adds `draft-review`, `draft-meta-analysis`, `review-manuscript`, `polish-prose`,
  and the `manuscript` sub-agent; clarifies ledger-save scope for read-only/peer-review vs.
  product-artifact skills and documents the licensing boundary for Müller et al. (2018) Table 1.

## Impact

- Modified plugin: `plugins/disseminate/` (+4 skills, +1 agent, updated `plugin.json`,
  `reporting-checklist`, and `references/equator-guidelines.md`).
- Modified tests/bench/docs: `bench/tasks/routing-lifecycle.yaml`, `.claude-plugin/marketplace.json`,
  `README.md`, `docs/motivation.md`, `docs/funding/catalyst-fit.md`, `docs/roadmap.md`,
  `docs/writing/SPEC.md`, `paper/main.md`.
- Total registered counts after apply: **23 plugins, 50 skills (41 planner + 9 capability routers),
  10 agents (8 capability doers + `project/coordinator` + `disseminate/manuscript`)**.
