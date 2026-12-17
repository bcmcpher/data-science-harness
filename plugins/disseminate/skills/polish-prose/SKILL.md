---
name: polish-prose
description: >
  Run a focused two-pass clarity revision (macrostructure before microstructure) on a selected
  manuscript passage — tightening topic sentences, old-to-new sentence flow, active voice,
  concision, terminology consistency, and claim-vs-proof wording while keeping every statistic,
  citation, and scientific claim intact. Use whenever the user asks to "polish this section",
  "tighten this paragraph", "improve the flow of my Introduction", "edit this prose for clarity",
  "cut word count without losing meaning", or "check topic sentences" — even if they just paste a
  paragraph and say it reads clunkily. Do NOT trigger for full scientific peer review (use
  disseminate/review-manuscript) or scaffolding a new manuscript (use draft-manuscript /
  draft-review / draft-meta-analysis).
argument-hint: '<file-or-passage> [--lines <start-end>] [--mode suggest|in-place]'
plane: workflow
stamped: [M]
---

# Skill: polish-prose

Tighten existing academic prose so the burden of clarity sits on the writer rather than the reader
(Carandini, 2022). Editing wording before fixing paragraph structure wastes effort on sentences that
should be moved or cut, so this skill always runs **macrostructure before microstructure**
(Kallestinova, 2011) — while treating every reported number, citation, and epistemic hedge as
immutable scientific evidence.

Load `plugins/disseminate/references/writing/prose-craft.md` before revising.

## When to use
- Tightening a drafted section or passage (Introduction, Methods, Results, Discussion, Abstract, or
  review subsection) for clarity, flow, and concision.
- Do NOT use to critique study design or statistical validity (`disseminate/review-manuscript`) or
  to invent new scientific content (`draft-manuscript` / `draft-review` / `draft-meta-analysis`).

## Steps
1. **Confirm scope and edit mode.**
   - Read the target passage and enough surrounding context (one section up/down) to understand the
     section's argument and established terminology.
   - Default to **`suggest` mode** for pasted text (return revised text + rationale) and confirm
     whether the user wants **`in-place` edits** when given a file path.
   - Note the section type: Methods commonly keeps past passive voice where the actor is irrelevant,
     whereas Introduction and Discussion favor active voice and clear agency (Kallestinova, 2011;
     Carandini, 2022).
2. **Load `plugins/disseminate/references/writing/prose-craft.md`.**
3. **Pass 1 — Macrostructure (paragraph unity & argument flow).**
   - Extract the **topic sentence** of every paragraph in sequence. Check whether reading only the
     topic sentences gives a coherent summary of the passage (Carandini, 2022).
   - Check each paragraph for the four-part arc (**topic sentence → evidence → analysis →
     transition**; Fried, 2021): flag any paragraph that makes two unrelated points, leaves evidence
     uninterpreted, or opens with an author name ("Smith 2019…"; Baumeister, 2013).
   - Propose paragraph splits, merges, or reordering *before* line editing.
4. **Pass 2 — Microstructure (sentence flow, voice, concision, terminology).**
   - **Old → new information flow:** place familiar context at the start of each sentence and new
     emphasis at the end, chaining consecutive sentences (Gopen & Swan, 1990; Carandini, 2022).
   - **Voice & strong verbs:** keep voice/POV consistent within each paragraph; replace
     nominalizations ("provided an analysis of") and weak linking verbs ("is dependent on") with
     direct verbs ("analyzed", "depends on").
   - **Concision:** cut fillers and intensifiers ("very", "clearly", "obviously", "essentially",
     "quite", needless "respectively") whenever removal preserves meaning; check consistent numeric
     decimal precision without altering reported values.
   - **Terminology consistency:** pick one exact term per concept and keep it unchanged throughout
     (no "elegant variation" synonyms that make readers wonder whether the construct changed).
   - **Claim vs. proof:** keep speculation ("X argued/proposed") visibly distinct from empirical
     evidence ("X demonstrated in N=…") without silently strengthening or weakening the author's
     claims.
5. **Verify invariants before returning or writing.**
   - Diff the original against the revision and confirm **zero** numbers, p-values, confidence
     intervals, sample sizes, citation keys, figure/table references, or epistemic qualifiers were
     dropped, altered, or fabricated. Flag any ambiguity (e.g., unclear referent, inconsistent term
     across two paragraphs) for the author rather than guessing.
6. **Save only when editing a tracked manuscript file in place.**
   - If the user asked for an in-place edit on a tracked project file, save cleanly:
     ```bash
     datalad save -m "$(printf 'polish-prose: clarify <section> for <id>\n\nDSH-Op: polish-prose\nDSH-Stage: disseminate\nDSH-Product: <id>')"
     ```
7. **Report** using the concise summary template below.

## Output template
```markdown
## Macrostructure Pass
- **Topic-sentence check:** [do topic sentences read as a coherent summary? any paragraph splits/merges/reorders]
- **Flagged ambiguities (author decision needed):** [unclear referents, terminology conflicts, or "none"]

## Revised Passage
[Polished text — preserving every number, citation key, and claim-strength qualifier]

## Microstructure Changes & Invariant Check
- **Key edits:** [old→new flow, nominalizations/fillers cut, terminology unified, word-count delta]
- **Invariants verified:** numbers unchanged, citations unchanged, claim strength unchanged
```

## Constraints
- **Never alter scientific claims, statistics, numbers, p-values, CIs, or citation keys.** Clarity
  edits improve *how* an argument reads, never *what* the data show; if a number has inconsistent
  precision (e.g., `61.37%` beside `61%`), flag it for the author rather than rounding silently.
- **Never fabricate citations, examples, or supporting evidence** to patch a logical gap — flag the
  gap instead.
- **Never silently change claim strength** (turning "suggests" into "proves", or softening a
  necessary limitation).
- **Never run microstructure edits without checking paragraph macrostructure first.** Polishing a
  paragraph that belongs in another section hides structural problems behind smooth prose.
- Keep edits scoped to the user-selected passage; do not touch unrelated sections or project data.

## Sources
- Carandini (2022), *eNeuro* 9(6):ENEURO.0497-22.2022 (`doi:10.1523/ENEURO.0497-22.2022`) — burden of clarity, one point per paragraph, topic sentences, strong verbs, concision, terminology consistency.
- Gopen & Swan (1990), *Am Sci* 78(6):550–558 — old→new information placement and reader expectations.
- Kallestinova (2011), *Yale J Biol Med* 84(3):181–190 (PMC3178846) — two-pass macro→micro revision, paragraph POV consistency, eliminating nominalizations.
- Fried (2021) & Baumeister (2013) — four-part paragraph arc, avoiding name-first paragraphs, claim-vs-proof accuracy.
- Bundled guide: `plugins/disseminate/references/writing/prose-craft.md`.
