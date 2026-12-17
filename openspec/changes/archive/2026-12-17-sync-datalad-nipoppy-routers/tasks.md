## 1. DataLad 1.6.2 backports

- [x] 1.1 Update `plugins/datalad-cli/skills/datalad/references/verbs/push.md` with `--data auto` and corrected `auto-if-wanted` semantics
- [x] 1.2 Update `plugins/datalad-cli/references/siblings-and-remotes.md` (Git sibling vs special remote, S3 `initremote`, WebDAV `create-sibling-webdav` via `datalad-next`, `whereis --json` copy counting, `--data` table)
- [x] 1.3 Update `plugins/datalad-cli/references/annex-content-states.md` (`--nocheck` / `--if-dirty` deprecation wording)

## 2. Rebuild nipoppy-cli for Nipoppy 0.4.8

- [x] 2.1 Replace the four `nipoppy-*` skills and stale 0.4.5/0.4.7 references with one `nipoppy-cli` router skill and four upstream 0.4.8 topic references (`study-setup.md`, `curation.md`, `pipelines.md`, `hpc.md`), preserving the four command classes and mutating-command provenance boundary
- [x] 2.2 Update `plugins/nipoppy-cli/.claude-plugin/plugin.json`, `plugins/nipoppy-cli/README.md`, and `plugins/nipoppy/agents/nipoppy-doer.md`
- [x] 2.3 Update `plugins/process/skills/run-pipeline/SKILL.md` and `plugins/curate/skills/raw-to-bids/SKILL.md` to `logs/nipoppy/`
- [x] 2.4 Bump `tests/envs/nipoppy/pyproject.toml` + `uv.lock` to `nipoppy==0.4.8` and update `tests/e2e-smoke.sh` (`--study`, `logs/nipoppy/track_curation/`, `--skip-container`)
- [x] 2.5 Reconcile counts (64 → 61 skills) in `README.md`, `.claude-plugin/marketplace.json`, `docs/motivation.md`, `docs/funding/catalyst-fit.md`, `paper/main.md`

## 3. Verify

- [x] 3.1 Verify live Nipoppy 0.4.8 (`init`, `track-curation`, `status`, `pipeline create/validate/install --skip-container/list`, `process --simulate`)
- [x] 3.2 Run `npm run spec:validate`, `tests/lint-plugins.py --strict`, `tests/lint-plugins-selftest.py`, `tests/check-bench-fixtures.py`, and `npm run paper:check`
