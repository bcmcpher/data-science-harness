## Context

`datalad-cli` already transitioned from 19 per-verb skills to one router skill (`datalad`) routing
to verb references. Upstream `nipoppy-skills` made the same transition (one `nipoppy-cli` router
skill routing by study state and request to four topic references for Nipoppy 0.4.8).

## Decisions

**D1. One router skill in `nipoppy-cli`, preserving the four command classes.** Consolidating the
four `nipoppy-*` skills into `plugins/nipoppy-cli/skills/nipoppy-cli/SKILL.md` reduces always-loaded
skill descriptions and distractor overlap ahead of `wikiskill` evaluation. The four command classes
(`query`, `bookkeeping`, `mutating`, `setup`) and the prohibition on running mutating commands live
bare remain the opening section of the router skill and the contract in `nipoppy-doer.md`.

**D2. Pin and test against Nipoppy 0.4.8.** `tests/envs/nipoppy/pyproject.toml` pins `0.4.8`; live
probing confirmed `--study` (replacing `--dataset`), `logs/nipoppy/<cmd>/` (replacing
`logs/<cmd>/`), deprecation of `--regenerate`, and `--skip-container` on `pipeline install`.

**D3. Backport only verified DataLad 1.6.2 fixes.** `plugins/datalad-cli/` keeps its newer
single-router architecture and ambient hooks while incorporating the three verified 1.6.2 fixes
from `my-skills` (`push --data`, special remotes/WebDAV, `whereis --json` copy counting).
