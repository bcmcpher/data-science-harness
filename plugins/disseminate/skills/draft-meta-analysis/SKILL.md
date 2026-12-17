---
name: draft-meta-analysis
description: >
  Structure a systematic review or neuroimaging meta-analysis (CBMA or IBMA) around Müller et al.'s
  ten simple rules, PRISMA 2020 flow reporting, PROSPERO pre-registration, and reproducible
  meta-analysis tooling (NiMARE, Neurosynth Compose, NiMADS). Use whenever the user asks to "draft
  a meta-analysis", "write an ALE meta-analysis", "structure a neuroimaging meta-analysis", "CBMA
  manuscript", "IBMA paper", "systematic review and meta-analysis", or "Neurosynth Compose paper" —
  even if they only mention pooling brain coordinates or combining studies quantitatively. Do NOT
  trigger for qualitative narrative reviews (use disseminate/draft-review), primary empirical papers
  (use disseminate/draft-manuscript), or instantiating a verbatim reporting checklist (use
  disseminate/reporting-checklist).
argument-hint: '[--product <id>] [--type cbma|ibma|effect-size] [--out <path>]'
plane: workflow
stamped: [M, A]
---

# Skill: draft-meta-analysis

Scaffold a reproducible **systematic review / quantitative meta-analysis** manuscript — with
first-class support for neuroimaging coordinate-based (**CBMA**: ALE, MKDA, SDM/ES-SDM) and
image-based (**IBMA**) syntheses. Meta-analyses are vulnerable to undisclosed inclusion drift,
underpowered experiment counts, mixed coordinate spaces, and over-interpreting spatial convergence
as effect magnitude (Müller et al., 2018); baking these checks into the manuscript scaffold catches
design gaps before writing hardens them.

Load `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` (Sections 3–5) and
`plugins/disseminate/references/writing/article-anatomy.md` before scaffolding. Read `project.yaml`
and DataLad provenance (`dsh-log`) and save directly via `datalad save`.

## When to use
- The author is drafting a **systematic review / quantitative meta-analysis** (general effect-size
  pooling, neuroimaging CBMA, or IBMA) for a `paper` product.
- If the synthesis is qualitative across heterogeneous methods, redirect to `disseminate/draft-review`.
- If the protocol is not yet frozen before data extraction, suggest `govern/preregister` (PROSPERO)
  first so researcher degrees of freedom are constrained a priori.

## Steps
1. **Confirm synthesis type, product, and provenance.**
   - Read `project.yaml` for the product `id`, any `preregistration` obligation (PROSPERO ID), and
     recorded `datalad run` / `container-run` commits (`bash plugins/datalad-cli/scripts/dsh-log.sh`)
     that executed the meta-analysis (e.g., NiMARE / Neurosynth Compose / NiMADS scripts).
   - Confirm whether this is **CBMA** (peak coordinates), **IBMA** (unthresholded maps), or
     **general effect-size meta-analysis**, and which algorithm is used (ALE, MKDA, SDM/ES-SDM,
     random-effects model).
2. **Load bundled references.**
   - Read `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` (Müller 10 rules +
     Kent et al. 2026 Neurosynth Compose / NiMARE / NiMADS) and
     `plugins/disseminate/references/writing/article-anatomy.md`.
3. **Scaffold the meta-analysis manuscript** at `manuscript/meta-analysis.md` (or the author's
   chosen path) with explicit provenance-backed Methods and structured prompts covering all ten
   Müller rules:
   - **Protocol & registration:** PROSPERO ID (or `[TODO: register via govern/preregister]`) and
     clear separation of pre-registered vs. exploratory/post-hoc analyses.
   - **Search & PRISMA 2020 flow:** databases (PubMed, Web of Science, BrainMap/NeuroStore, grey
     literature), search dates/strings, two-investigator double-check procedure, and a PRISMA flow
     count table (identified → screened → assessed → included, with exclusion reasons).
   - **Inclusion, power, and coverage checks:** explicit research question and paradigm/contrast
     criteria; experiment count check (flagging ALE's ~17–20 experiment guideline from Eickhoff et
     al., 2016 when CBMA/ALE is used); whole-brain coverage rule (excluding ROI/SVC/partial-brain
     analyses that violate the whole-brain null); single reference space (MNI or Talairach, naming
     any transform); within-subject multiple-contrast pooling rule (Turkeltaub et al., 2012).
   - **Included-experiment metadata table:** structured stub (`study_id`, `n`, `task/paradigm`,
     `contrast`, `coordinate_space`, `source`, `author_supplied_data`).
   - **Inference & diagnostics:** a priori multiple-comparison correction (e.g., ALE cluster-level
     FWE with voxel-forming *p* < 0.001, cluster *p* < 0.05; or ES-SDM thresholds), plus
     post-hoc diagnostics (contribution analysis, funnel plots / publication bias, heterogeneity
     *I*², meta-regression) explicitly labeled exploratory.
   - **Interpretation guardrail (CBMA):** prompt the Results and Discussion to interpret CBMA as
     **spatial convergence across studies**, never as stronger activation or gray-matter magnitude
     (unlike IBMA/ES-SDM, which preserve direction/magnitude).
   - **Reproducible artifacts & sharing:** wire in recorded NiMARE / NiMADS / Neurosynth Compose
     bundles, container digests, and planned sharing of unthresholded results (NeuroVault / ANIMA)
     plus DataLad provenance.
4. **Register and save.**
   - Record the manuscript path under the product's `outputs[]` in `project.yaml`, then save:
     ```bash
     datalad save -m "$(printf 'draft-meta-analysis: scaffold meta-analysis for <id>\n\nDSH-Op: draft-meta-analysis\nDSH-Stage: disseminate\nDSH-Product: <id>')"
     ```
5. **Report** the scaffold path, which Methods fields were auto-filled from DataLad provenance vs.
   marked `[TODO]`, any flagged methodological risks (missing PROSPERO ID, low experiment count,
   ROI/SVC ambiguity), and recommend `disseminate/reporting-checklist` (bundled PRISMA 2020 +
   COBIDAS; canonical DOI pointer for Müller Table 1).

## Output template
```markdown
# [TODO: Specific title naming the construct, modality, and meta-analytic method]

## Abstract
<!-- Research question, databases/cutoff, k experiments (N subjects), method, main convergence/effect, registration ID. -->

## 1. Introduction
<!-- CARS 3 moves: territory, gap requiring quantitative synthesis, specific question & hypotheses. -->

## 2. Methods
### 2.1 Protocol & Pre-registration
- **PROSPERO / registration:** [from project.yaml obligations[] or TODO]
- **Deviations / post-hoc analyses:** [explicitly separated from planned analyses]

### 2.2 Search Strategy, Screening & Verification
- **Databases & dates:** [TODO]
- **Double-check procedure:** [two independent extractors/verifiers; avoid error-prone PDF copy-paste]
- **PRISMA 2020 Flow Counts:** identified=[TODO] → screened=[TODO] → full-text=[TODO] → included=[TODO]

### 2.3 Eligibility, Coverage & Coordinate Harmonization
- **Whole-brain coverage rule:** [confirm ROI/SVC/partial-brain excluded]
- **Reference space & transforms:** [MNI | Talairach; transform named]
- **Multiple contrasts per subject group:** [pooled/averaged or single representative contrast]
- **Power / experiment count:** k=[TODO] experiments (ALE benchmark: ≥~17–20)

### 2.4 Quantitative Synthesis & Error Control
- **Algorithm & software:** [auto-filled from dsh-log / container digest, e.g. NiMARE / Neurosynth Compose / NiMADS]
- **Multiple-comparison correction (a priori):** [TODO]
- **Diagnostics (exploratory):** [contribution analysis, funnel plot, I², meta-regression]

## 3. Results
- **Table 1 — Included Experiments:** | Study | N | Task/Stimuli | Contrast | Space | Source | Notes |
- **Primary synthesis outputs:** [linked to derivatives/cmp-<slug>/]
- **Diagnostics:** [linked outputs, clearly marked post-hoc]

## 4. Discussion
<!-- CBMA caveat: interpret significant clusters as *spatial convergence*, not activation magnitude. -->

## 5. Data, Code & Map Availability
- **Provenance & executable bundle:** [DataLad dataset, NiMADS/NiMARE bundle, container digest, NeuroVault/ANIMA/DOI]
```

## Constraints
- **Never fabricate PRISMA counts, experiment tables, peak coordinates, sample sizes, or statistics.**
  Every number must come from recorded outputs or author input; mark gaps `[TODO]`.
- **Never present CBMA convergence as effect-size magnitude.** State the distinction explicitly in
  both Results and Discussion prompts so the paper does not overclaim.
- **Never reproduce Müller et al. (2018) Table 1 verbatim** as a bundled checklist (Elsevier CC
  BY-NC-ND 4.0 is incompatible with CC BY 4.0 redistribution). Direct checklist instantiation to
  `disseminate/reporting-checklist` (bundled PRISMA 2020 + COBIDAS + canonical DOI for Müller
  Table 1).
- **Separate pre-registered from post-hoc analyses** everywhere in Methods and Results.
- Keep `project.yaml` schema-valid and run `datalad save` directly in the main thread.

## Sources
- Müller et al. (2018), *Neurosci Biobehav Rev* 84:151–161 (`doi:10.1016/j.neubiorev.2017.11.012`) — ten simple rules for neuroimaging meta-analysis (CBMA/IBMA power, whole-brain coverage, coordinate space, multiple contrasts, FWE thresholds, diagnostics, convergence caveat).
- Page et al. (2021), *BMJ* 372:n71 (`doi:10.1136/bmj.n71`) — PRISMA 2020 reporting items and flow reporting.
- Kent et al. (2026) & NiMARE / Neurosynth Compose / NiMADS ecosystem — reproducible, living neuroimaging meta-analyses.
- Bundled guides: `plugins/disseminate/references/writing/reviews-and-meta-analyses.md`, `plugins/disseminate/references/writing/article-anatomy.md`.
