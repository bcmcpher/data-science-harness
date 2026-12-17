---
name: preregister
description: >
  Freeze a comparison's specification before execution and register it externally (OSF
  Registrations / ClinicalTrials.gov / PROSPERO), recording a confirmatory obligation in the ledger.
  Trigger on "preregister", "pre-register this comparison", "freeze the analysis plan", "register
  the hypothesis", "confirmatory analysis", "lock the spec before running". This is the right end of
  the rigor spectrum for analyze/propose-comparison — the frozen spec becomes a tracked obligation.
plane: workflow
stamped: [S, T, A]
---

# Skill: preregister

Turn a comparison into a **confirmatory** one: freeze its specification *before* any data is
analyzed, register that spec with an external registry, and record it as an outstanding
**obligation** in the ledger. The frozen spec is the STAMPED spec-centric research object
(Self-contained, Tracked, Actionable) — the durable thing; the later run is Ephemeral and is checked
*against* this spec. You own the freeze/registration judgment, and you save it yourself with
`datalad save`.

> This is the confirmatory path of `analyze/propose-comparison`. A "preregistration" recorded *after*
> looking at the outcome is not one — the freeze must precede execution. `analyze/run-comparison`
> then checks results against the registered spec and any deviation is reportable.

## When to use
- A comparison should be confirmatory: its hypothesis, inputs, and analysis plan are to be frozen
  and registered before running (often right after `propose-comparison` picks the confirmatory mode).
- Do NOT use for exploratory quick queries (just `propose-comparison`), or to execute the analysis
  (`run-comparison`), or to resolve/track existing obligations (`govern/obligations`).

## Steps
1. **Freeze the spec** — capture the immutable specification for the comparison's `cmp/<slug>`
   branch: `what` (hypothesis), `why`, `inputs`, `expected_outputs`, and the **analysis plan**
   (model, primary outcome, exclusions, corrections). Write it as a durable, versioned file
   (e.g. `code/prereg/<slug>.md`) so the frozen text is itself tracked. Confirm with the user that
   this is final — after registration it does not change.
2. **Register externally** — guide the user to submit the frozen spec to the appropriate registry
   (OSF Registrations, ClinicalTrials.gov, PROSPERO for systematic reviews) and obtain the
   registration **id/URL**. The harness records the reference the user provides; it does not
   fabricate or auto-submit one. If registration is pending, record the obligation as `pending`
   with no `ref` yet and note that the ref must be added once assigned.
3. **Record the obligation** — add to `project.yaml` `obligations[]` (per `docs/project-ledger.md`):
   `{ id: prereg-<slug>, kind: preregistration, description: "<what>; frozen for cmp/<slug>",
   due: <optional date>, status: pending, ref: <registration URL or omit> }`.
4. **Save and record in one step** — the commit is the record; nothing is appended to a log.
   ```bash
   datalad save -m "$(printf 'preregister cmp/<slug>: freeze spec + register (<ref>)\n\nDSH-Op: preregister\nDSH-Stage: govern\nDSH-Obligation: prereg-<slug> opened')" code/prereg/<slug>.md project.yaml
   ```
   Use exactly one `-m`.
5. **Report** — the frozen spec path, the registration ref (or that it is pending), the new pending
   obligation, and that `run-comparison` must check outcomes against this spec — deviations are
   reportable. The obligation is discharged (via `govern/obligations`) once the confirmatory
   comparison is completed as specified.

## Constraints
- **Freeze precedes execution** — never "preregister" a comparison whose outcome has already been
  seen; presenting post-hoc findings as confirmatory is HARKing (Kerr, 1998) and breaks the
  hypothesis-testing vs. hypothesis-generating separation preregistration exists to protect (Nosek
  et al., 2018). If outcomes were already seen, record the comparison honestly as exploratory
  (`propose-comparison`).
- **The frozen spec is immutable after registration** — preregistration is a plan, not a prison
  (Nosek et al., 2018): when a deviation is necessary, do not edit the frozen file silently; record
  the deviation transparently (what changed, when, why, and its impact on interpretation; Willroth
  & Atherton, 2024) as a new comparison/decision record.
- Never fabricate a registration id/URL — record only what the registry actually assigned.
- Add the obligation per the ledger conventions, and keep the ledger schema-valid. Record activity
  in the commit's `DSH-*` lines; never append to `project.yaml` `log`. Save with `datalad save`
  yourself.

## Sources
- Nosek et al. (2018), *PNAS* 115(11):2600–2606 (`doi:10.1073/pnas.1708274114`) — separating confirmatory (hypothesis-testing) from exploratory (hypothesis-generating) work.
- Kerr (1998), *Pers Soc Psychol Rev* 2(3):196–217 (`doi:10.1207/s15327957pspr0203_4`) — HARKing (Hypothesizing After the Results are Known).
- Willroth & Atherton (2024), *Adv Methods Pract Psychol Sci* 7(1):25152459231213802 (`doi:10.1177/25152459231213802`) — structured, transparent reporting of preregistration deviations.
- Macdonald et al. (2026), *STAMPED principles for reproducible research objects* (§3.12.1) — specification-centric research objects.
