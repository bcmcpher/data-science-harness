---
title: A lifecycle harness for governable, re-executable research products
short_title: data-science-harness
exports:
  - format: pdf
    template: arxiv_two_column
---

+++ {"part": "abstract"}

<!-- DRAFT. All four moves are now written (~200 words). Revisit after the evaluation section
settles: this is the paragraph most likely to overclaim, and the Status move is the one that
goes stale first. -->

**Problem.** Assistants can now execute analyses faster than the surrounding record can be
maintained by hand, so provenance, administrative context, and the terms under which data may be
reused fall behind the science they describe. Technically portable data are not necessarily
governably reusable data [@botes2026lawinsidemachine].

**Approach.** We describe `data-science-harness`, a harness-agnostic set of assistant configurations
that separates *research process* from *tool mechanics* across two planes, and routes every
computation and every administrative change through a single DataLad provenance chain. A versioned
project ledger carries products, obligations, and credit alongside the data. The default export is a
living compendium: a provenanced dataset, a re-executable article, an agent-callable method bundle,
and a self-hostable deployment, cross-linked by persistent identifier.

**Status.** Both planes are built: 23 plugins, 50 skills (41 workflow planners and 9 capability
router skills), 10 agents (8 capability doers paired with command-level toolboxes, plus workflow
agents `project/coordinator` and `disseminate/manuscript`), with DataLad used natively, specified by
23 OpenSpec records and held to a structural lint. Locked per-tool test
environments exercise the prescribed command lines against
real tools (DataLad, containers/Neurodocker/ReproNim, Nipoppy, HeuDiConv, con-duct, PyNIDM,
Neurobagel, ReproSchema, MyST, pyinfra dry-run, and Zenodo sandbox), while production archive
deposits and agent-level evaluation have not been run. The evaluation protocol in this paper is
specified and **unrun**, and no number reported anywhere in this work comes from a measurement of
the harness's effect.

**Contribution.** An architecture in which governance is a by-product of ordinary work rather than a
compliance step applied afterwards, together with an evaluation protocol — specified before any
capability was measured — for determining whether that claim holds.

+++

<!--
WRITING NOTES FOR THIS FILE

The abstract is the last thing to write. Until the evaluation section is settled, any abstract
written here will overclaim.

Two things this abstract must NOT do:
  - report a benchmark number (none exist)
  - describe Brain Researcher as complementary without saying where the interface is

The Status move must be regenerated from disk, never edited from memory. As of this draft:
23 plugins, 50 registered skills (41 planner / 9 toolbox), 8 doers paired 1:1 with 8 `*-cli`
toolboxes plus `datalad-cli` (no doer; native), 10 agents (8 doers + `coordinator` + `manuscript`), 23 specs. Check `tests/e2e-smoke.sh` and
`tests/envs/` before repeating any claim about which tools have been run live.

Structure to follow (Schwabe 2016 funnel; see docs/writing/article-anatomy.md):
problem → why existing approaches fall short → what we built → what we found → what it means.
With no results, the fourth move becomes "what we specified" and must be labelled as such.
-->
