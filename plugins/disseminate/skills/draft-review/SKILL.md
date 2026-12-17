---
name: draft-review
description: >
  Scaffold a thesis-driven narrative or literature review organized by ideas and theory rather than
  paper-by-paper summaries. Use whenever the user asks to "draft a literature review", "write a
  narrative review", "synthesize this literature", "outline a review paper", "organize these papers
  into a review", or "structure a conceptual review" — even if they just bring a folder of notes or
  a BibTeX file and want to turn it into a review article. Do NOT trigger for primary empirical
  articles (use disseminate/draft-manuscript), quantitative or coordinate-based meta-analyses (use
  disseminate/draft-meta-analysis), or critiquing an existing draft (use disseminate/review-manuscript).
argument-hint: '[--product <id>] [--out <path>]'
plane: workflow
stamped: [M]
---

# Skill: draft-review

Turn a topic, reading notes, or a grouped `project.yaml` product into a **thesis-driven narrative
review** scaffold. A narrative review succeeds when it advances or evaluates a theoretical framework
across methodologically diverse studies; an annotated bibliography organized paper-by-paper rarely
advances a field because readers cannot see how individual findings bear on a unifying claim
(Baumeister, 2013).

Load `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` (Sections 1–2) and
`plugins/disseminate/references/writing/prose-craft.md` before scaffolding. Read `project.yaml` and
save the scaffold directly via `datalad save` in the main thread.

## When to use
- The author wants to plan or draft a **narrative / literature / conceptual review** combining
  studies with heterogeneous methods, measures, or questions.
- Confirm the review type first: if the author intends to pool quantitative effect sizes or peak
  brain coordinates across comparable studies, redirect to `disseminate/draft-meta-analysis`.

## Steps
1. **Confirm scope, product, and core thesis.**
   - Read `project.yaml` to locate an existing `paper`-kind product (or ask for a short product `id`
     to register one) and inspect any existing bibliography (`*.bib`), decision logs, or notes.
   - Ask the author for their **working take-home thesis** (the theory they are building or
     evaluating) and their **search scope** (databases, keywords, date/journal bounds). If the
     author does not have a thesis yet, help frame 2–3 candidate theoretical questions rather than
     defaulting to a descriptive summary.
2. **Load the bundled craft guides.**
   - Read `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` (Baumeister
     framework) and `plugins/disseminate/references/writing/prose-craft.md` (especially
     claim-vs-proof wording and avoiding name-first paragraphs).
3. **Scaffold an idea-organized review outline** at `manuscript/review.md` (or the author's chosen
   path) using the template below. Never organize subsections paper-by-paper; group evidence under
   conceptual steps, mechanisms, or competing hypotheses so every cited study links explicitly back
   to the take-home thesis.
4. **Build in the four critical passes** as explicit author prompts in the scaffold:
   - **Search transparency:** databases, search strings, inclusion criteria, and citation-chasing
     steps so readers can judge coverage.
   - **Methodological convergence & null evidence:** prompt the author to compare findings across
     distinct methods (convergence across methods outweighs repetition of one shared bias) and to
     note null or unpublished findings where available.
   - **Summary critique + counterexample pass:** end each major thematic subsection with a
     strengths/weaknesses appraisal and include a dedicated **Counterexamples & boundary
     conditions** subsection to counter confirmation bias.
   - **Explicit conclusion verdict & research agenda:** prompt the author to pick one of
     Baumeister's four conclusion types (*supported*, *current best guess*, *inconclusive*, or
     *false*) and close with prioritized next studies.
5. **Register and save.**
   - Add the scaffold path under the product's `outputs[]` in `project.yaml` (preserving valid
     schema), then save:
     ```bash
     datalad save -m "$(printf 'draft-review: scaffold narrative review for <id>\n\nDSH-Op: draft-review\nDSH-Stage: disseminate\nDSH-Product: <id>')"
     ```
6. **Report** the scaffold path, the working thesis, which conceptual themes were created, any
   `[TODO]` gaps (search criteria, counterexamples, missing sources), and suggest next steps
   (`disseminate/polish-prose`, `disseminate/review-manuscript`).

## Output template
```markdown
# [TODO: Working title stating the take-home claim — finalize last]

## Abstract
<!-- 1 substantive paragraph stating the framework, evidence base, verdict, and future priority. -->

## 1. Theoretical Framework & Scope
- **Take-home thesis:** [author's thesis or competing models]
- **Why a narrative review:** [methodological diversity / theory-building rationale]
- **Literature search:** [TODO: databases, keywords, date range, citation-chasing bounds]

## 2. Evidence Organized by Idea
### 2.1 [Theme / Mechanism 1]
<!-- Lead paragraphs with ideas, not author names. Distinguish what each study *claimed* vs. *showed*. -->
- **Methodological convergence & null findings:** [TODO]
- **Subsection critique:** [strengths, shared biases, limits]

### 2.2 [Theme / Mechanism 2]
...

## 3. Counterexamples, Exceptions & Boundary Conditions
<!-- Deliberate search for findings that challenge the thesis. -->

## 4. General Discussion
- **Conclusion classification:** [TODO: supported | current best guess | inconclusive | false]
- **Limitations of the evidence base:** [TODO]
- **Priorities for future research:** [TODO: concrete next designs/tests]
```

## Constraints
- **Never fabricate studies, findings, sample sizes, or citations.** A plausible-sounding citation
  in a review pollutes the literature record; mark missing evidence `[TODO: source needed]`.
- **Do not organize paper-by-paper or open paragraphs with author names** ("Smith 2019 found…") —
  name-first structure hides the argument and turns synthesis into a list.
- **Keep claim and proof distinct.** The same citation format covers speculation and controlled
  evidence, so prompt the author to specify *how* each cited study reached its conclusion.
- **Keep the review open to revising the thesis.** Treat null results and counterexamples as
  essential evidence rather than nuisances to bury.
- Run ledger updates and `datalad save` directly in the main thread; keep `project.yaml` valid.

## Sources
- Baumeister (2013), in Prinstein (ed.) *The Portable Mentor*, pp. 119–132 — thesis-driven narrative reviews, idea-based organization, search reporting, methodological convergence, four conclusion types, counterexamples, future-research agenda.
- Carandini (2022), *eNeuro* 9(6):ENEURO.0497-22.2022 (`doi:10.1523/ENEURO.0497-22.2022`) & Gopen & Swan (1990), *Am Sci* 78(6):550–558 — paragraph unity, topic sentences, old→new flow.
- Bundled guides: `plugins/disseminate/references/writing/reviews-and-meta-analyses.md`, `plugins/disseminate/references/writing/prose-craft.md`.
