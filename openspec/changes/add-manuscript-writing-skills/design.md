## Context

`docs/writing/SPEC.md` designed six writing skills (two enhancements to existing skills + four new
skills) and a dedicated `manuscript` sub-agent backed by five writing reference guides. Those five
guides were bundled into `plugins/disseminate/references/writing/` in `bundle-writing-references`,
and `draft-manuscript` + `reporting-checklist` were refined with primary-source citations. Four new
skills (`draft-review`, `draft-meta-analysis`, `review-manuscript`, `polish-prose`) and the
`manuscript` sub-agent remain to be built.

## Decisions

**D1. Workflow-plane placement and agent classification (`disseminate/agents/manuscript.md`).**
All four skills have `plane: workflow` and live under `plugins/disseminate/skills/`. The
`manuscript` agent lives at `plugins/disseminate/agents/manuscript.md` (mirroring
`plugins/project/agents/coordinator.md`, the other workflow-plane specialist agent). Because
`tests/lint-plugins.py`'s `_capability_doers()` excludes workflow plugins, `disseminate` is **not**
counted as a capability-plane doer. Because `manuscript` declares `Edit` and `Write` tools, it MUST
NOT pin `model:` (`PINNABLE_AGENTS` stays `{"bids-doer", "coordinator"}`).

**D2. Strict license boundary on Müller et al. (2018) Table 1.**
`openspec/specs/disseminate/spec.md` forbids reconstructing checklists from recall and requires
every bundled verbatim checklist under `plugins/disseminate/references/` to carry an open
redistribution basis compatible with this repository's `CC-BY-4.0` content license. Müller et al.
(2018) (*Neuroscience & Biobehavioral Reviews*, `doi:10.1016/j.neubiorev.2017.11.012`) is published
by Elsevier under **CC BY-NC-ND 4.0**, so its Table 1 MUST NOT be copied verbatim into
`plugins/disseminate/references/`. Instead:
- `reporting-checklist` instantiates bundled **PRISMA 2020** (CC BY 4.0) + **COBIDAS** (CC BY 4.0)
  for neuroimaging meta-analyses, and points to Müller et al. (2018) Table 1 via its canonical DOI
  in `references/equator-guidelines.md` (marked `Bundled: no (CC BY-NC-ND 4.0)`).
- `draft-meta-analysis` uses the original synthesis prompts in
  `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` to structure the manuscript.

**D3. Product-artifact saves vs. read-only / passage-editing operations.**
- `draft-review` and `draft-meta-analysis` scaffold manuscript products in the dataset, register
  their path under `products[].outputs[]`, and save via `datalad save` with `DSH-Op`,
  `DSH-Stage: disseminate`, and `DSH-Product`.
- `review-manuscript` operates read-only by default (especially when peer-reviewing an external
  manuscript, where confidentiality forbids committing privileged text into an unrelated project
  repo). For an internal draft in the current project, it writes a review file and saves with
  `DSH-*` lines only when explicitly asked.
- `polish-prose` edits only the user-selected passage in place (or prints a suggested revision when
  asked for non-destructive feedback) and saves via `datalad save` with `DSH-Op: polish-prose` when
  editing a tracked manuscript product.

**D4. Graceful degradation and routing benchmark parity.**
Every one of the four skills works standalone in harnesses without sub-agent support; `manuscript`
is an optional standing-context entry point for Author/Reviewer sessions. All four skills are added
to `bench/tasks/routing-lifecycle.yaml` with `expected_delegates_to: []`, keeping 100% routing
fixture coverage across workflow planners.

## Risks / Trade-offs

- [Overlap between `draft-manuscript`, `draft-review`, and `draft-meta-analysis` triggers] → Keep
  each skill's `description` sharp with explicit article-type trigger phrases and "Do NOT trigger
  for …" cross-pointers, and include routing tasks in `bench/tasks/routing-lifecycle.yaml` to test
  discrimination empirically in `wikiskill`.
- [Risk of `polish-prose` silently softening caveats or altering statistics] → Bake an explicit
  invariant into both `polish-prose` and `manuscript`: every number, p-value, effect size, citation
  key, and epistemic qualifier (claim vs. proof) MUST survive unchanged, and any ambiguity is
  flagged rather than rewritten.
- [External peer-review confidentiality] → `review-manuscript` MUST default to read-only stdout
  output and warn against saving an external manuscript or review into a shared repository.

## Open Questions

- Should `manuscript` be invoked directly by users (like `coordinator`), or should `draft-review` /
  `review-manuscript` / `polish-prose` also optionally mention `manuscript` without declaring
  `delegates_to: [disseminate]`? (Default: direct user invocation like `coordinator`, with skills
  staying self-contained and `delegates_to: []` so standalone harnesses degrade cleanly and the
  two-plane delegation boundary stays pure.)
