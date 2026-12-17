# Roadmap

> **Status note:** Nothing listed below is built unless explicitly marked as an existing baseline.
> What *is* built today is specified in [`openspec/specs/`](../openspec/specs) (23 specs; 23 plugins,
> 46 skills, 9 agents). Each roadmap phase enters [`openspec/changes/`](../openspec/changes) as a
> validated OpenSpec change when work begins, and leaves when archived.

## Sequenced Implementation Order

The roadmap finishes the remaining workflow-plane skills first, hardens live tool coverage,
governance depth, and ReproNim integrations next, then runs quantitative `wikiskill` evaluation and
dogfoods the manuscript before revisiting packaging helpers.

| Order | Phase | Focus | Key outputs / acceptance criteria |
|---|---|---|---|
| **1** | **Manuscript writing skills + `manuscript` sub-agent** | Complete [`docs/writing/SPEC.md`](writing/SPEC.md) | Add `disseminate/draft-review`, `disseminate/draft-meta-analysis`, `disseminate/review-manuscript`, `disseminate/polish-prose`, and the non-pinnable `manuscript` sub-agent loading `plugins/disseminate/references/writing/` |
| **2** | **`analyze/literature-search`** | Complete the last planned workflow skill | Thin BibTeX / metadata helper (PubMed, Semantic Scholar) and bridge to neuroimaging meta-analysis tooling (NiMARE / Neurosynth Compose); never fabricates citations |
| **3** | **Live tool-test coverage** | Close remaining gaps in `tests/e2e-smoke.sh` | Fix host `myst` exit-1 strict warning in the scaffolded compendium block; add locked envs / live checks for Jupyter Book (v1/v2), `repo2data`, MCP bundle startup + reproduction test harness, local SNOMED OWL lookup, OSF/DataCite sandbox/test paths, and `liab` apply against a disposable container/VM |
| **4** | **Governance & ledger schema extensions** | Deeper machine-readable governance | Add consent scope & data-use restrictions (GA4GH DUO terms) to `schemas/project.schema.json`; add structured claim/review verdicts bound to product identifiers; evolve `delegates_to` toward richer machine-readable capability descriptors |
| **5** | **ReproNim / neuroimaging ecosystem depth** | Deepen real-world neuroimaging tool paths | Live `datalad-next` S3/WebDAV sibling smoke test; live Nipoppy 0.4.8 container execution (beyond `--simulate`) under `datalad run` + `con-duct`; locked test env for `@bids/validator` (and final decision on `bids-validator` vs. `bids-cli` naming) |
| **6** | **Quantitative `wikiskill` evaluation** | Measure routing, provenance, reproducibility, and cost | Run `routing` (42 tasks in `bench/tasks/routing-lifecycle.yaml`) + `cost` (including `compute_usage` via `con-duct`) pilot; add end-to-end task fixtures for `provenance` and `reproducibility` probes; compare pre-consolidation (61–64 skills) vs. single-router (46 skills) context overhead and routing accuracy |
| **7** | **Paper & dogfooding** | Complete and re-execute the manuscript | Fill `paper/sections/01-intro.md`–`05-discussion.md` with measured `wikiskill` results (zero unmeasured numbers); dogfood `disseminate/executable-article` so `paper/` is the harness's first re-executable compendium product |
| **8** | **Packaging & multi-harness CLI *(deferred)*** | Distribution helper (`ds-harness`) | Python CLI (`ds-harness`) wrapping install/validate/update/prune lifecycle and adding target adapters for Cursor, GitHub Copilot, Windsurf, and Gemini CLI beyond `bin/install.sh` (Claude Code + OpenCode) |

---

## Phase Details

### Phase 1 — Manuscript writing skills + `manuscript` sub-agent
- **Source spec:** [`docs/writing/SPEC.md`](writing/SPEC.md)
- **Already landed:** Writing reference bundle in `plugins/disseminate/references/writing/` (5 guides),
  citation-grounded `draft-manuscript` and `reporting-checklist`, and 24 primary-source entries in
  `docs/references/references.bib`.
- **Remaining:** Implement `draft-review`, `draft-meta-analysis`, `review-manuscript`,
  `polish-prose`, and the `manuscript` sub-agent in `plugins/disseminate/`, plus structural lint
  coverage and `bench/tasks/routing-lifecycle.yaml` updates.

### Phase 2 — `analyze/literature-search`
- **Scope:** Lightweight BibTeX/metadata collection (PubMed, Semantic Scholar) and integration hook
  for meta-analysis pipelines (NiMARE, Neurosynth Compose) feeding `draft-meta-analysis`.
- **Guardrail:** Strictly verify every returned DOI/PMID/BibTeX entry from a live API response or
  user-supplied file; never recall citations from model memory.

### Phase 3 — Live tool-test coverage
- Resolve the pre-existing host `myst 1.10.1` strict exit-1 warning in `tests/e2e-smoke.sh`'s
  compendium section so the live suite exits 0 cleanly.
- Add gated live assertions (and locked `tests/envs/` where applicable) for:
  - Jupyter Book v1/v2 build & execution-error detection
  - `repo2data` declaration parsing and `datalad run` handoff
  - MCP agent-bundle server boot check + sample reproduction test execution
  - Offline SNOMED local OWL lookup fixture
  - OSF / DataCite test-account verification paths (where test endpoints allow)
  - `liab` apply verification against a disposable local container/VM

### Phase 4 — Governance & ledger schema extensions
- **Data-use & consent restrictions:** Extend `schemas/project.schema.json` (preserving
  `additionalProperties: false` strictness) to carry structured consent scope and GA4GH Data Use
  Ontology (DUO) restrictions, closing part of the gap highlighted by Botes (2026) between portable
  and governably reusable data.
- **Claim records & analytic-rigor interface:** Define a structured claim/verdict attachment on
  ledger `products[]` (e.g. Brain Researcher-style commitment hashes and verdicts: `accepted`,
  `qualified`, `revised`, `blocked`, `rejected`, `deferred`) without blurring provenance tracking
  into claim adjudication.
- **Capability descriptors:** Explore machine-readable tool capability/input-output metadata
  alongside `delegates_to` to improve planner→doer routing accuracy.

### Phase 5 — ReproNim / neuroimaging ecosystem depth
- Add live `e2e-smoke.sh` coverage for `datalad-next` cloud special remotes (S3 / WebDAV sibling
  setup and push/get, matching the 1.6.2 rules in `datalad-cli`).
- Extend the Nipoppy 0.4.8 live smoke test beyond `process --simulate` to run a minimal local `.sif`
  pipeline end-to-end under `datalad run` wrapped in `con-duct`.
- Add a locked environment for `@bids/validator` (Deno/Node) under `tests/envs/` and settle whether
  `bids-cli/skills/bids-validator` remains `bids-validator` or normalizes to `bids-cli`.

### Phase 6 — Quantitative `wikiskill` evaluation
- Execute the [`docs/evaluation.md`](evaluation.md) protocol via
  [`wikiskill`](https://github.com/bcmcpher/wikiskill):
  1. **Routing + Cost pilot:** run all 42 tasks in `bench/tasks/routing-lifecycle.yaml` against
     harness-on vs. harness-off baselines, measuring token/time/intervention overhead and
     `con-duct` compute telemetry.
  2. **Router-consolidation ablation:** compare pre-consolidation multi-skill toolboxes (61–64
     skills) vs. single-router toolboxes (46 skills) on `context_overhead` and routing accuracy.
  3. **Provenance & Reproducibility task suites:** author concrete end-to-end tasks in
     `bench/tasks/` exercising `datalad`, `nipoppy`, `heudiconv`, `containers`, and `annotate`,
     scored against `bench/rubrics/provenance-completeness.yaml` and fresh-clone rebuild checks.

### Phase 7 — Paper & dogfooding
- Replace skeleton notes in `paper/sections/01-intro.md` through `05-discussion.md` with prose
  grounded in measured `wikiskill` outputs (keeping built / specified / measured strictly distinct).
- Dogfood `disseminate/executable-article` (and `compendium-cli`) so `paper/` regenerates its
  evaluation tables and figures from provenanced `wikiskill` outputs inside a pinned container.

### Phase 8 — Packaging & multi-harness CLI *(deferred to end)*
- Build the Python `ds-harness` packaging helper only after the skill surface, governance schema,
  and evaluation findings settle.
- Extend adapters beyond `bin/install.sh` (Claude Code, OpenCode) to Cursor (`.mdc`), GitHub
  Copilot (`.instructions.md`), Windsurf, and Gemini CLI, with automated translation tests.
