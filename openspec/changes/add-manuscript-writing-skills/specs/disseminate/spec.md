## ADDED Requirements

### Requirement: Narrative reviews organize around an explicit thesis rather than paper-by-paper summaries

`disseminate/draft-review` MUST scaffold a narrative or literature review around an explicit
take-home thesis organized by ideas or theory rather than paper-by-paper summaries, loading
`plugins/disseminate/references/writing/reviews-and-meta-analyses.md` and `prose-craft.md`. The
scaffold MUST include prompts for search-strategy reporting, methodological convergence/diversity,
explicit conclusion classification (supported, best guess, inconclusive, or false), a summary
critique and counterexample search, and future-research priorities, and MUST NOT fabricate studies
or citations.

#### Scenario: Scaffolding a literature review for a product

- **WHEN** an author requests a narrative or literature review scaffold
- **THEN** `draft-review` produces an idea-organized outline with thesis, search-reporting,
  critique/counterexample, and conclusion prompts, registers it under the product in `project.yaml`,
  and saves with `DSH-Op: draft-review`

### Requirement: Meta-analysis drafting enforces reproducible synthesis rules and CBMA interpretation bounds

`disseminate/draft-meta-analysis` MUST scaffold a systematic review or neuroimaging meta-analysis
report grounded in `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` and
`article-anatomy.md`, prompting for PROSPERO pre-registration, a PRISMA flow diagram, a full
included-experiment metadata table, whole-brain and single-coordinate-space verification, multiple
within-subject contrast handling, double-checked extraction, a priori multiple-comparison
correction, and post-hoc diagnostics. It MUST distinguish CBMA spatial convergence from activation
magnitude, reference reproducible tooling (NiMARE / Neurosynth Compose / NiMADS) where applicable,
and MUST NOT fabricate coordinates, experiment counts, or statistical outputs.

#### Scenario: Scaffolding a coordinate-based neuroimaging meta-analysis

- **WHEN** an author starts a neuroimaging meta-analysis manuscript
- **THEN** `draft-meta-analysis` scaffolds the required synthesis tables, power/registration/space
  checks, and CBMA convergence-vs-magnitude caveat, registers the draft under the product, and saves
  with `DSH-Op: draft-meta-analysis`

### Requirement: Manuscript reviewing delivers structured, constructive, confidential critiques

`disseminate/review-manuscript` MUST critique a draft following
`plugins/disseminate/references/writing/reviewing-manuscripts.md` and the bundled writing guides,
organizing feedback by manuscript section with numbered points, separating major scientific flaws
from summarized minor/editorial issues, giving a rationale and actionable fix for each key point,
and judging revision potential (correctable vs. non-correctable problems). It MUST operate
read-only by default so privileged peer-review manuscripts are never written or committed into a
repository without explicit user instruction, and MUST surface COI and confidentiality reminders.

#### Scenario: Reviewing an external manuscript for a journal

- **WHEN** a user asks to review a peer-review manuscript
- **THEN** `review-manuscript` returns a section-organized, numbered critique without writing or
  committing files to the dataset, and reminds the user of COI and confidentiality obligations

#### Scenario: Reviewing an internal project draft

- **WHEN** a user asks to review a draft belonging to a tracked product and explicitly requests
  saving the critique
- **THEN** `review-manuscript` writes the review artifact and saves it with `DSH-Op: review-manuscript`

### Requirement: Prose polishing improves clarity without altering claims, numbers, or citations

`disseminate/polish-prose` MUST revise a user-selected manuscript passage in two passes —
macrostructure (paragraph unity, topic sentences, logical progression) before microstructure
(old→new sentence flow, concision, terminology consistency) — following
`plugins/disseminate/references/writing/prose-craft.md`. It MUST preserve every reported number,
statistic, citation key, and epistemic qualifier (claim vs. proof) verbatim, flagging ambiguities
rather than silently changing meaning.

#### Scenario: Polishing a Results or Discussion passage

- **WHEN** an author asks to tighten a selected manuscript section
- **THEN** `polish-prose` improves paragraph and sentence clarity while keeping all numeric results,
  citations, and claim-strength hedges intact

### Requirement: A dedicated manuscript sub-agent provides standing Author and Reviewer modes

`plugins/disseminate/agents/manuscript.md` MUST provide a workflow-plane specialist agent operating
in Author mode and Reviewer mode over the bundled guides in
`plugins/disseminate/references/writing/`. It MUST declare text-focused tools only (no analysis
execution or provenance-mutating commands), MUST NOT pin a `model:` because it edits files, MUST NOT
fabricate results, statistics, or citations, and MUST remain optional so all `disseminate` writing
skills work standalone in harnesses without sub-agent support.

#### Scenario: Structural lint checks the manuscript sub-agent

- **WHEN** `tests/lint-plugins.py --strict` runs
- **THEN** `plugins/disseminate/agents/manuscript.md` passes with zero errors, has no `model:` pin,
  is listed in `plugins/disseminate/.claude-plugin/plugin.json`, and `disseminate` remains a
  workflow plugin rather than a capability-plane doer

## MODIFIED Requirements

### Requirement: Reporting compliance is recorded item by item

`disseminate/reporting-checklist` MUST select the applicable guideline — an EQUATOR checklist such as
CONSORT 2025, STROBE, PRISMA 2020 or ARRIVE 2.0, and COBIDAS alongside it for neuroimaging —
instantiate it against the product, and record compliance per item. Checklist items MUST be copied
from bundled reference text under `plugins/disseminate/references/`, in the guideline's own wording
and order, never from model recall. Each reference file MUST name the authoritative source it derives
from **and the basis on which that source may be redistributed**, with the date that basis was
checked. Guidelines published under licences incompatible with verbatim redistribution (such as
Müller et al., 2018 Table 1 under CC BY-NC-ND 4.0) MUST be catalogued as unbundled companions
pointing to their canonical source rather than reproduced verbatim. The skill MUST NOT state that a
product is compliant with a guideline.

#### Scenario: Preparing a neuroimaging meta-analysis for submission

- **WHEN** `reporting-checklist` is applied to a neuroimaging meta-analysis product
- **THEN** it instantiates the bundled PRISMA 2020 and COBIDAS checklists verbatim and points the
  author to Müller et al. (2018) Table 1 at its canonical DOI without reconstructing its items

#### Scenario: A guideline is not bundled

- **WHEN** the applicable guideline has no reference file
- **THEN** the skill reports that it cannot produce a checked list and names the canonical source,
  rather than reconstructing the items — including partially, because a partial checklist is
  submitted as though it were whole

#### Scenario: A guideline's checklist is published under more than one licence

- **WHEN** the same checklist is distributed both from the guideline's own site without a licence and
  in an openly licensed journal article
- **THEN** the bundled text derives from the licensed publication, and the reference file says which
  one and why

### Requirement: Every product and release is recorded in the ledger

Each product-producing skill in this plugin MUST register its output as or against a product in
`project.yaml` and save with `datalad save` in a commit carrying `DSH-Op`, `DSH-Stage` and
`DSH-Product` lines. Read-only critiques (`review-manuscript` by default) MUST NOT mutate the ledger
or dataset unless the user explicitly asks to save a review artifact for a tracked product; passage
edits (`polish-prose`) MUST save with `DSH-Op: polish-prose` when editing a tracked manuscript file.

#### Scenario: Any product-producing dissemination step completes

- **WHEN** an article, review, meta-analysis scaffold, bundle, checklist, release, or deployment is
  produced
- **THEN** the ledger names it, and the commit that records it carries `DSH-Op`, `DSH-Stage` and a
  `DSH-Product` line naming the product

#### Scenario: A read-only review completes

- **WHEN** `review-manuscript` runs in its default read-only mode
- **THEN** no file is written and `project.yaml` and the git tree remain unchanged
