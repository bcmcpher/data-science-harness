---
name: draft-manuscript
description: >
  Scaffold an IMRaD primary research manuscript for a product and auto-fill the Methods,
  Data-availability, and provenance sections from the DataLad history and the project ledger.
  Trigger on "draft the manuscript", "start the paper", "write up the results", "IMRaD scaffold",
  "methods section", "data availability statement". Produces the paper product's write-up; the
  science/argument stays the author's. Do NOT trigger for narrative literature reviews (use
  disseminate/draft-review), systematic reviews or meta-analyses (use
  disseminate/draft-meta-analysis), peer review (use disseminate/review-manuscript), or tightening
  an existing passage (use disseminate/polish-prose).
plane: workflow
stamped: [M]
---

# Skill: draft-manuscript

Turn a grouped **paper** product into a manuscript skeleton whose *mechanical* sections are filled
from provenance — Methods from the recorded `datalad run`/`container-run` commands, a
Data-availability statement from the ledger's products/DOIs, and a provenance appendix from the
DataLad history. The scientific narrative (Intro, interpretation, Discussion) is the author's; the
harness fills only what it can derive faithfully, and structures the author prompts around
evidence-based scientific writing practices (`plugins/disseminate/references/writing/article-anatomy.md`,
`plugins/disseminate/references/writing/prose-craft.md`, and `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` for reviews or
meta-analyses). History/ledger reads and the save run directly, in the main thread.

## When to use
- A paper product exists in `products[]` (via `analyze/manage-product`) and the author wants a
  manuscript scaffold to write into.
- Do NOT invent results or claims — this scaffolds structure and fills provenance-derived text only.

## Steps
1. **Identify the product and article type** — the `paper`-kind product `id`, the comparisons it
   groups, and whether this is a primary research article (default), narrative review, or
   systematic review / meta-analysis. Load `plugins/disseminate/references/writing/article-anatomy.md` and
   `plugins/disseminate/references/writing/prose-craft.md` (plus `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` if a review or
   meta-analysis). Recommend drafting **inside-out** rather than top-to-bottom: figures/storyboard
   first → Methods → Results → Introduction → Discussion → Abstract & Title last (Schwabe et al.,
   2016).
2. **Gather provenance** — read the `datalad run`/`container-run` commits for the product's
   comparisons (`git log --grep='\[DATALAD RUNCMD\]'` on the relevant branches, or
   `bash plugins/datalad-cli/scripts/dsh-log.sh` filtered to `"run":true`) for their commands,
   inputs, and outputs, plus any `docs/decisions/` rationale records. Use this to write a faithful
   **Methods** paragraph (what was run, in which container, on which inputs) and a **provenance
   appendix** (Sandve et al., 2013).
3. **Scaffold IMRaD with cited structural prompts** — write `manuscript/` (or the author's chosen
   path): `index.md` organized as an hourglass (Fried, 2021) that serves Kazdin's (2013) three
   tasks — *description* (replicable details), *explanation* (rationale for each design/analysis
   choice), and *contextualization* (why the gap matters):
   - **Title & Abstract** — leave as last-to-finalize stubs: specific active-voice title ≤ ~15
     words without empty frames ("A study of…") (Schwabe et al., 2016; Kazdin, 2013); single
     substantive paragraph abstract with no vacuous placeholders ("implications are discussed")
     (Kazdin, 2013; Carandini, 2022).
   - **Introduction** — author prompt structured by the CARS three moves (establish territory →
     establish niche → occupy niche with explicit questions/hypotheses; Kallestinova, 2011),
     funneling general → specific in ~≤500 words (Schwabe et al., 2016).
   - **Methods** — auto-filled from step 2 (commands, container digest/version, software versions,
     inputs, and linked decision rationales from `docs/decisions/`), organized consistently in past
     tense without mid-paragraph voice shifts (Kallestinova, 2011) and aligned with the applicable
     EQUATOR / COBIDAS items as pre-writing prompts (Kazdin, 2013; Nichols et al., 2017). Mark
     anything uncertain `[TODO: confirm]` rather than guessing.
   - **Results** — a stub per comparison pointing at its `derivatives/cmp-<slug>/` outputs and
     figures (referenced parenthetically, e.g. `(Fig. 1)`, rather than "Figure 1 shows…";
     Carandini, 2022), prompting the author to report findings without interpretation and link
     statistics to meaning (Schwabe et al., 2016).
   - **Discussion** — author prompt running specific → general in three moves: (1) open with
     objective and main conclusions, (2) contextualize against prior work and alternative
     explanations, (3) close with non-apologetic limitations and broader implications
     (Kallestinova, 2011; Schwabe et al., 2016; Carandini, 2022).
   - **Data & code availability** — from the ledger: dataset/product DOIs (or "pending release" if
     unreleased), the DataLad dataset, container recipe/digest, and pre-registration reference if
     present.
   - Include a short prose-craft reminder in comments: one point per paragraph led by a topic
     sentence (Carandini, 2022), old → new sentence flow (Gopen & Swan, 1990), one consistent term
     per concept, and two-pass revision (macrostructure before microstructure; Kallestinova, 2011).
4. **Register + save** — record the manuscript path under the product's `outputs[]`; save:
   ```bash
   datalad save -m "$(printf 'draft-manuscript: scaffold IMRaD for <id>\n\nDSH-Op: draft-manuscript\nDSH-Stage: disseminate\nDSH-Product: <id>')"
   ```
5. **Report** — the manuscript path, which sections were auto-filled vs. left to the author, the
   recommended inside-out drafting order, and the next steps (`disseminate/reporting-checklist`,
   then `dataset-release`/`link-outputs`).

## Constraints
- Fill only provenance-derivable text (Methods, availability, provenance). Never fabricate results,
  statistics, citations, or claims; mark gaps `[TODO]`.
- Read history/ledger and run the save yourself; keep the ledger schema-valid. Record the manuscript
  under the product's `outputs[]` (upsert per the conventions).
- The manuscript is a product artifact — it does not modify the comparisons or their data.
- Keep prose-craft guidance as structural prompts for the author rather than silently rewriting
  scientific claims or softening uncertainty (Carandini, 2022).

## Sources
- Schwabe, López-Bendito & Ribeiro (2016), *Eur J Neurosci* 43(10):1279–1283 (`doi:10.1111/ejn.13215`) — inside-out writing order, funnel Intro / inverted Discussion, figures as storyboard, linking statistics to meaning.
- Carandini (2022), *eNeuro* 9(6):ENEURO.0497-22.2022 (`doi:10.1523/ENEURO.0497-22.2022`) & Gopen & Swan (1990), *Am Sci* 78(6):550–558 — topic sentences, old→new sentence flow, parenthetical figure citation, terminology consistency.
- Kallestinova (2011), *Yale J Biol Med* 84(3):181–190 (PMC3178846) — CARS three-move Intro, three-move Discussion, paragraph voice consistency, macro→micro revision.
- Kazdin (2013), in Prinstein (ed.) *The Portable Mentor*, pp. 145–161 — description/explanation/contextualization tasks, substantive titles/abstracts, reporting standards as pre-writing checklists.
- Nichols et al. (2017), *Nat Neurosci* 20(3):299–303 (`doi:10.1038/nn.4500`, COBIDAS) & Sandve et al. (2013), *PLOS Comput Biol* 9(10):e1003285 (`doi:10.1371/journal.pcbi.1003285`) — provenance-backed Methods and reproducibility reporting.
- Bundled guides: `plugins/disseminate/references/writing/article-anatomy.md`, `plugins/disseminate/references/writing/prose-craft.md`, `plugins/disseminate/references/writing/reviews-and-meta-analyses.md`.
