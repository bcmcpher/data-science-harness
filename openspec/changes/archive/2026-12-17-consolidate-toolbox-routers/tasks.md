## 1. Consolidate `containers-cli` (5 → 1)

- [x] 1.1 Create `plugins/containers-cli/skills/containers-cli/SKILL.md` router + `references/{dockerfile,neurodocker,repronim-containers,oci-build,apptainer}.md` preserving all pinning/refusal rules and `scripts/check-runtimes.sh`
- [x] 1.2 Remove the five old skill directories and update `plugins/containers-cli/.claude-plugin/plugin.json` and `plugins/containers/agents/containers-doer.md`

## 2. Consolidate `annotate-cli` (4 → 1)

- [x] 2.1 Create `plugins/annotate-cli/skills/annotate-cli/SKILL.md` router + `references/{bagel-cli,pynidm,reproschema,snomed-lookup}.md` preserving per-backend degradation and `scripts/check-backends.sh`
- [x] 2.2 Remove the four old skill directories and update `plugins/annotate-cli/.claude-plugin/plugin.json` and `plugins/annotate/agents/annotate-doer.md`

## 3. Consolidate `compendium-cli` (4 → 1)

- [x] 3.1 Create `plugins/compendium-cli/skills/compendium-cli/SKILL.md` router + `references/{myst,jupyter-book,repo2data,mcp-scaffold}.md` preserving all build/provenance refusals and `scripts/check-tools.sh`
- [x] 3.2 Remove the four old skill directories and update `plugins/compendium-cli/.claude-plugin/plugin.json` and `plugins/compendium/agents/compendium-doer.md`

## 4. Consolidate `archive-cli` (3 → 1)

- [x] 4.1 Create `plugins/archive-cli/skills/archive-cli/SKILL.md` router + `references/{zenodo,osf,datacite}.md` preserving readiness gates, relate-merge rules, and `scripts/check-readiness.sh`
- [x] 4.2 Remove the three old skill directories and update `plugins/archive-cli/.claude-plugin/plugin.json` and `plugins/archive/agents/archive-doer.md`

## 5. Consolidate `heudiconv-cli` (3 → 1)

- [x] 5.1 Create `plugins/heudiconv-cli/skills/heudiconv-cli/SKILL.md` router + `references/{inspect,heuristic,convert}.md` preserving two-pass scratch isolation, ReproIn detection, `.heudiconv/` annex rule, and `scripts/check-heudiconv.sh`
- [x] 5.2 Remove the three old skill directories and update `plugins/heudiconv-cli/.claude-plugin/plugin.json` and `plugins/heudiconv/agents/heudiconv-doer.md`

## 6. Consolidate `liab-cli` (2 → 1)

- [x] 6.1 Create `plugins/liab-cli/skills/liab-cli/SKILL.md` router + `references/{pyinfra,forgejo}.md` preserving plan-by-default, explicit apply confirmation, visibility refusal, and `scripts/check-tools.sh`
- [x] 6.2 Remove the two old skill directories and update `plugins/liab-cli/.claude-plugin/plugin.json` and `plugins/liab/agents/liab-doer.md`

## 7. Tests, counts, and verification

- [x] 7.1 Update skill-presence assertions in `tests/e2e-smoke.sh` (compendium, annotate, containers, archive, heudiconv, liab) to check each router `SKILL.md` and its `references/<name>.md` files
- [x] 7.2 Update `.claude-plugin/marketplace.json`, `README.md`, `docs/motivation.md`, `docs/funding/catalyst-fit.md`, and `paper/main.md` (61 → 46 skills: 37 planner + 9 toolbox)
- [x] 7.3 Verify `bin/install.sh` (including `--prune` on a simulated prior install) for OpenCode and Claude Code
- [x] 7.4 Run `npm run spec:validate`, `tests/lint-plugins.py --strict`, `tests/lint-plugins-selftest.py`, `tests/check-bench-fixtures.py`, `npm run paper:check`, and `tests/e2e-smoke.sh`
