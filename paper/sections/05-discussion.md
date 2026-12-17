# Discussion

<!-- SKELETON. -->

## What this design buys

<!--
Three claims, each traceable to openspec/specs/ and each stated at the strength the evidence
supports — which, with no executed evaluation, means "designed to" and not "shown to":

  1. Governance as a by-product. Provenance and administrative record are produced by doing the
     work, not by a separate act of discipline. Anything requiring separate discipline is skipped
     under deadline.
  2. Recombination. The plane separation means a workflow can swap one capability for another
     without rewriting the process; the mechanically checked planner/doer contract keeps that from
     decaying into convention.
  3. Coupling. Four living-compendium artifacts from one chain, cross-linked by identifier, rather
     than four separately maintained outputs that drift.

Resist "we show". Nothing here is shown yet.
-->

## Limitations

<!--
ORDER MATTERS. First limitation first.

1. NOTHING HAS BEEN EVALUATED. The protocol in section 04 is specified and unrun. Every claim about
   the harness's effect on work quality is a design argument, not a measurement. This is the
   limitation a reader should take away, and it goes first.

2. TOOL-TESTED IS NOT AGENT-EVALUATED. Both planes are structurally complete — 8 doers, each paired
   1:1 with a toolbox, and DataLad's toolbox used natively by the main thread — and locked per-tool
   test environments (`bin/test-envs`) now exercise real DataLad, containers (including Neurodocker
   and ReproNim/containers), Nipoppy (`init`/`track-curation`/`status`/`process --simulate`),
   HeuDiConv + dcm2niix, con-duct, PyNIDM, Neurobagel, ReproSchema, MyST, pyinfra `--dry`, and
   Zenodo sandbox deposits. Be specific about what remains unexercised from `tests/e2e-smoke.sh` and
   `.github/workflows/ci.yml`:

     - Production Zenodo, OSF and DataCite deposits, Jupyter Book, `repo2data`, MCP bundle
       execution, SNOMED lookup, and `liab` apply remain unexercised live.
     - `tests/e2e-smoke.sh` runs the shell commands that skills prescribe, not an LLM agent driving
       the skills and doers.
     - The e2e job is `if: github.event_name == 'workflow_dispatch'` — it never runs on push or PR.
       CI checks structure and specs, and says so in its own header.
     - Apptainer is deliberately not installed in CI, so container-execution paths run only locally.

   State what a green suite does and does not mean. It means the structural contract holds and the
   prescribed CLI invocations work against pinned tool versions. It says nothing about whether an
   agent selects and follows the skills reliably or whether the harness improves anyone's research
   record.

3. The lint checks structure, not meaning. It catches a stale count, a dead change-link, a
   delegation naming a plugin that provides no agent. It cannot catch a sentence that is simply
   wrong: a reconciliation pass on this repository found eleven documentation drifts, of which the
   extended lint caught five. Concede this directly — the mechanically checkable contract is one of
   the contribution claims, so its limits belong in the same paper.

4. Single-project experience. The design comes from one context; generality is asserted, not
   demonstrated.

5. Governance scope is project-level. @botes2026lawinsidemachine asks for agent-level access control
   and machine-decidable consent across federated repositories. A project-level tool cannot deliver
   that. The narrow claim is that a durable, versioned governance record is a precondition, and that
   the ledger schema does not yet carry consent scope or use restrictions at all.

6. No claim adjudication. We record what was done; we do not judge whether a claim is supported.
   @chen2026brainresearcher does, and does it better than we could bolt on.

7. Harness dependence. The content is Markdown and portable in principle, but it is exercised on two
   assistants. Portability to the other four named targets is designed, not tested.

Follow @chen2026brainresearcher's example here — their limitations section is direct about
same-dataset multiverse, possible training-data memorization, internal review-layer calibration, and
unmeasured runtime. A limitations section that reads as thorough is more persuasive than one that
reads as defensive.
-->

## Relationship to analytic-rigor harnesses

<!--
Reprise section 02's positioning in one tight paragraph, and make the constructive claim:

  Brain Researcher's review layer produces verdicts — accepted, qualified, revised, blocked,
  rejected, deferred — that should attach to a durable, versioned, citable artifact. This harness
  produces exactly that artifact and records no verdicts about it. The concrete integration is a
  claim record bound to a provenanced product identifier: their adjudication, our provenance chain.

@chen2026brainresearcher name "claim records as shared, contestable infrastructure across
laboratories" as future work. That is the point of contact, and it is worth proposing explicitly
rather than gesturing at.
-->

## Future work

<!--
  - Finish the remaining workflow skills: the manuscript writing skills + `manuscript` sub-agent
    (docs/writing/SPEC.md) and `analyze/literature-search`.
  - Close live tool-test gaps in `tests/e2e-smoke.sh` (Jupyter Book, `repo2data`, MCP bundle
    execution, local SNOMED OWL, `liab` apply, `datalad-next` cloud remotes, live Nipoppy container
    execution, `@bids/validator` locked env).
  - Extend the ledger to carry consent scope and use restrictions, per
    @botes2026lawinsidemachine's structured-metadata argument. GA4GH's data-use vocabulary is the
    obvious candidate and lands in the same place as controlled-term annotation.
  - Claim records bound to product identifiers — the integration above — and richer machine-readable
    capability descriptors alongside `delegates_to`.
  - Run the evaluation protocol via `wikiskill`: routing + cost pilot first (including router
    consolidation ablation), then end-to-end provenance and reproducibility task suites.
  - Dogfood: the first executable article this harness produces should be this paper.
  - Revisit packaging (`ds-harness` Python CLI + Cursor/Copilot/Windsurf/Gemini CLI adapters) once
    the skill surface and evaluation settle. See `docs/roadmap.md` for the sequenced order.
-->

## Availability

<!--
Repository, license (MIT for code; CC BY 4.0 for this content), and the OpenSpec change record as
the roadmap.

Point at openspec/specs/ as the authoritative description of what is built, and openspec/changes/ as
what is planned. That is a small but real contribution to the reader: it means "what does this
actually do today" has a checkable answer that will not drift from the paper.
-->
