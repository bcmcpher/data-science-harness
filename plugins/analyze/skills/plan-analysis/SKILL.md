---
name: plan-analysis
description: >
  Choose a statistical approach for a comparison from the data's shape and the question being asked,
  and state the assumptions that choice rests on. Trigger on "what test should I use", "plan the
  analysis", "how should I analyze this", "which model fits this design", "is this paired or
  unpaired", "help me choose a statistical test". Do NOT trigger to create the comparison branch
  (analyze/propose-comparison), to write the script (analyze/scaffold-analysis), to run it
  (analyze/run-comparison), or to freeze a plan for pre-registration (govern/preregister).
plane: workflow
stamped: [T, A]
---

# Skill: plan-analysis

Turn a research question plus a dataset into a **named statistical approach with its assumptions
written down**, recorded in the ledger so the choice is auditable later.

> 🔧 **Do-it-yourself:** checking whether the assumptions hold is yours. This skill names the test
> the design implies and lists what that test requires; it does not test for normality, inspect
> residuals, or tell you the data are suitable. Those are analyses in their own right, and they run
> through `analyze/propose-comparison` and `analyze/run-comparison` like any other.

## When to use
- A comparison is being designed and the statistical approach is not yet settled.
- The design changed (a covariate added, repeated measures discovered) and the approach should be
  revisited before more work is built on it.
- Do NOT use to run anything, to interpret a result, or to decide whether a finding is real. For a
  confirmatory comparison, plan here and then freeze the plan with `govern/preregister` — this skill
  records a recommendation, not a commitment.

## Steps

1. **Establish the question and the design** — from the user, not from the data alone:
   - the outcome and the predictor(s), and which is which
   - the unit of observation, and whether observations are independent, paired, or nested
     (repeated sessions, multiple runs per subject, sites)
   - the outcome's type: continuous, count, binary, ordinal, time-to-event
   - covariates that must be adjusted for, and why each one is in the model
   - whether the comparison is exploratory or confirmatory
   If the design is ambiguous, ask. A within-subject design analyzed as between-subject is a wrong
   answer that looks like a right one.
2. **Look at the data's shape, not its values** — column names, dtypes, level counts, group sizes,
   and missingness per column. Choosing models after inspecting outcome distributions opens a
   data-dependent "garden of forking paths" that inflates false positives (Gelman & Loken, 2014).
   Read the data dictionary if one exists (`curate/gen-data-dict` writes it). Report the group sizes
   you found; if a cell is small, flag it explicitly (small samples reduce positive predictive value
   and exaggerate effect-size estimates; Button et al., 2013).
3. **Name one recommended approach and at most two alternatives.** For each: what it estimates, the
   design feature that motivates it, and what would make it the wrong choice. Prefer the simplest
   model that answers the question as asked, and state the rationale for each covariate explicitly
   (Nichols et al., 2017, COBIDAS).
4. **List the assumptions explicitly**, one line each, as things *to be checked* — independence,
   distributional form, homogeneity of variance, linearity, proportional hazards, whatever the
   approach requires (Lang & Altman, 2015, SAMPL; Nichols et al., 2017). State how each could be
   checked, and mark the whole list 🔧.
5. **State the multiple-comparison situation** — how many tests the plan implies and what family of
   tests would need correcting (Nichols et al., 2017). Do not pick a correction silently.
6. **Save** — run it yourself:
   ```bash
   datalad save -m "$(printf 'plan-analysis: <approach> for <question>; assumptions unchecked\n\nDSH-Op: plan-analysis\nDSH-Stage: analyze')"
   ```
7. **Report** — the approach, the alternatives, the assumption list, the multiple-comparison note,
   and the next step: `analyze/propose-comparison` to open the branch (then `govern/preregister`
   first if confirmatory), and `analyze/scaffold-analysis` to get a runnable stub.

## Constraints

- **Never assert that an assumption holds.** This skill lists what the approach requires; it does
  not verify it. "The outcome is approximately normal" is a claim about the data, and the data have
  not been analyzed yet (Lang & Altman, 2015).
- **Never report a statistic.** No p-value, effect size, confidence interval, power figure or
  correlation appears in the output of this skill, whether computed or recalled (Wasserstein &
  Lazar, 2016; Amrhein, Greenland & McShane, 2019). A number that arrives before the analysis will
  be quoted as if it came from one.
- **Never infer the design from column names.** `session`, `visit` or `run` suggest repeated
  measures and may not be; ask rather than guess, because the dependence structure is the thing most
  likely to be wrong and least likely to be noticed.
- **Do not compute a required sample size or post-hoc power figure and present it as the study's
  power.** Observed/post-hoc power is a 1:1 function of the p-value and adds no information (Hoenig
  & Heisey, 2001); a priori sample-size justification requires explicit design inputs (smallest
  effect size of interest, variance, alpha/power, or resource/precision bounds; Lakens, 2022) and
  runs as its own provenanced analysis.
- Do not select a multiple-comparison correction on the user's behalf; name the situation and the
  options.
- A recommendation is not a pre-registration. Only `govern/preregister` freezes a plan, and only the
  user decides the plan is final (Nosek et al., 2018).
- Run the save yourself; never append to `project.yaml` `log`.

## Sources
- Gelman & Loken (2014), *Am Sci* 102(6):460–465 (`doi:10.1511/2014.111.460`) — avoiding data-dependent model specification ("garden of forking paths").
- Wasserstein & Lazar (2016), *Am Stat* 70(2):129–133 (`doi:10.1080/00031305.2016.1154108`) & Amrhein, Greenland & McShane (2019), *Nature* 567:305–307 (`doi:10.1038/d41586-019-00857-9`) — moving beyond threshold-only p-value reporting.
- Hoenig & Heisey (2001), *Am Stat* 55(1):19–24 (`doi:10.1198/000313001300339897`) & Lakens (2022), *Collabra Psychol* 8(1):33267 (`doi:10.1525/collabra.33267`) — invalidity of post-hoc power and explicit a priori sample-size justification.
- Button et al. (2013), *Nat Rev Neurosci* 14(5):365–376 (`doi:10.1038/nrn3475`) — reliability risks of small sample cells in neuroscience.
- Nichols et al. (2017), *Nat Neurosci* 20(3):299–303 (`doi:10.1038/nn.4500`, COBIDAS) & Lang & Altman (2015), *Int J Nurs Stud* 52(1):5–9 (`doi:10.1016/j.ijnurstu.2014.09.006`, SAMPL) — explicit covariate, assumption, and multiple-comparison specification.
