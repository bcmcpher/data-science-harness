---
name: review-manuscript
description: >
  Critique a manuscript draft (your own, a collaborator's, or an external peer-review assignment)
  and produce a constructive, section-organized, numbered review separating major scientific issues
  from minor editorial nits and judging revision potential. Use whenever the user asks to "review
  this manuscript", "critique this draft", "write a peer review", "give reviewer-2 feedback", "is
  this paper ready to submit", or "check my draft for major flaws" — even if they just share a draft
  file and ask what a reviewer will object to. Operates read-only by default to protect peer-review
  confidentiality. Do NOT trigger for line-editing prose (use disseminate/polish-prose) or checking
  an EQUATOR/COBIDAS checklist item by item (use disseminate/reporting-checklist).
argument-hint: '<draft-path> [--type article|review|meta-analysis] [--context internal|peer-review] [--save <out-path>]'
plane: workflow
stamped: [M]
---

# Skill: review-manuscript

Produce a focused, constructive, section-organized critique of a manuscript draft. Effective peer
and internal reviews help authors and editors act on the **major scientific issues** (question
significance, design, methods, statistical validity, interpretation) rather than drowning them in
line-level copy-editing (Drotar, Wu & Rohan, 2013; Kazdin, 2013).

Load `plugins/disseminate/references/writing/reviewing-manuscripts.md` plus the matching craft guide
(`article-anatomy.md`, `reviews-and-meta-analyses.md`, and `prose-craft.md`) before critiquing.
**Default to read-only output** — never write or commit an external manuscript or review into a
project repository unless the user explicitly asks to save an internal review artifact.

## When to use
- Evaluating an internal manuscript draft before submission ("pre-submission peer review").
- Structuring a formal peer review of an external manuscript (strictly read-only; no repo writes).
- Do NOT rewrite the manuscript text here (`disseminate/polish-prose` owns prose revision) and do
  NOT fabricate a formal reporting checklist (`disseminate/reporting-checklist` owns bundled
  EQUATOR/COBIDAS checklists).

## Steps
1. **Establish context, article type, and confidentiality.**
   - Read the target draft completely before judging any section.
   - Determine whether this is an **internal draft** (part of the current project) or an **external
     peer-review assignment**, and classify the article type: primary research article, narrative
     review, or systematic review / meta-analysis.
   - If external peer review: surface a brief ethics reminder up front (confirm no conflict of
     interest; keep manuscript and review strictly confidential; do not commit or store the draft in
     a shared repo; check journal policy on author-facing accept/reject verdicts).
2. **Load the bundled review guides.**
   - Always load `plugins/disseminate/references/writing/reviewing-manuscripts.md`.
   - Also load `article-anatomy.md` (for primary research articles) or `reviews-and-meta-analyses.md`
     (for reviews or meta-analyses), plus `prose-craft.md` for global clarity checks.
3. **Evaluate the five core scientific criteria first** (Kazdin, 2013):
   - Is the research question relevant and significant?
   - Are the study design, sample/data, and methodology appropriate and transparently described?
   - Are analyses suitable, assumptions checked, and effect sizes/CIs/missing data reported?
   - Do conclusions and claims follow from the design and evidence (no overclaiming)?
   - Does the paper yield a clear incremental contribution?
4. **Separate major points from minor points and judge revision potential.**
   - **Major points:** flaws that limit validity, reproducibility, or significance. Classify each as
     **correctable** (fixable in revision) vs. **non-correctable** (fundamental design/measurement
     flaw), give a clear **rationale**, and suggest an **explicit actionable fix** (citing real
     methodological literature only when verified).
   - **Minor / editorial points:** summarize globally (e.g., recurring terminology drift, figure
     cross-referencing, typographical lapses) instead of listing every grammar slip; copy editors
     and `polish-prose` handle line-level edits.
   - Target a **concise ~1–2 page** review: prioritize the highest-leverage issues rather than
     padding a 40-point list.
5. **Emit the structured critique** using the template below (read-only to stdout by default).
6. **Optional save (internal drafts only, only when explicitly requested).**
   - Only if the user explicitly passes `--save <out-path>` (or asks to save) for an **internal**
     project product, write the review file, register it if appropriate, and run:
     ```bash
     datalad save -m "$(printf 'review-manuscript: internal critique for <id>\n\nDSH-Op: review-manuscript\nDSH-Stage: disseminate\nDSH-Product: <id>')"
     ```

## Output template
```markdown
## Summary & Revision Potential
- **Core contribution & strengths:** [2–4 sentences appraising what the paper does well]
- **Overall revision potential:** [correctable flaws vs. non-correctable design/data limits; omit
  explicit accept/reject recommendation in author-facing peer-review text unless journal asks]

## Major Points (by section)
### Introduction
1. **[Issue title]** *(correctable | non-correctable)* — **Why it matters:** [rationale]. **Suggested fix:** [concrete action].

### Methods
2. ...

### Results
3. ...

### Discussion
4. ...

## Minor & Editorial Points (summary)
- [Brief thematic summary of recurring clarity, figure/table integration, or formatting issues]

## Ethics & Process Notes *(peer-review mode)*
- Confirm no COI, maintain confidentiality, delete temporary manuscript copies after decision, and
  keep any confidential comments to the editor brief and consistent with the critique above.
```

## Constraints
- **Read-only by default.** Never write files or commit to git/DataLad during a review unless the
  user explicitly asks to save an internal project critique. External peer-review manuscripts are
  privileged and must never be committed to a project repository.
- **Never fabricate citations, statistics, or claims about the manuscript.** Quote or cite exact
  sections/lines you actually read; if a section or supplementary table was not provided, state that
  it was unavailable rather than assuming it is missing from the study.
- **Stay balanced, candid, and constructive.** Critique the work, never the authors; appraise
  strengths alongside weaknesses so the review is actionable.
- **Focus on major scientific points and revision potential**, not perfection or exhaustive
  copy-editing.
- **Never invent an editorial decision** ("accept"/"reject") in author-facing peer-review text
  unless the user explicitly states the journal requests one.

## Sources
- Drotar, Wu & Rohan (2013), in Prinstein (ed.) *The Portable Mentor*, ch. 11 — four qualities of effective reviews (clarity, specificity, constructiveness, thoroughness), section-organized numbered critiques, major-vs-minor split, revision potential, COI & confidentiality ethics.
- Kazdin (2013), in Prinstein (ed.) *The Portable Mentor*, ch. 10 — core scientific evaluation criteria.
- Schwabe, López-Bendito & Ribeiro (2016), *Eur J Neurosci* 43(10):1279–1283 (`doi:10.1111/ejn.13215`) — structural and presentation benchmarks.
- Bundled guides: `plugins/disseminate/references/writing/reviewing-manuscripts.md`, `article-anatomy.md`, `reviews-and-meta-analyses.md`, `prose-craft.md`.
