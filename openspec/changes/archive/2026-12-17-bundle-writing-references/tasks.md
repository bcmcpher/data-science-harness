## 1. Bundle writing references

- [x] 1.1 Copy `index.md`, `article-anatomy.md`, `prose-craft.md`, `reviews-and-meta-analyses.md`, and `reviewing-manuscripts.md` from `docs/writing/` to `plugins/disseminate/references/writing/`
- [x] 1.2 Remove the broken `../../resources/` relative link and `SPEC.md` reference inside the bundled `plugins/disseminate/references/writing/index.md` (note that source PDFs live outside installed bundles)
- [x] 1.3 Note in `docs/writing/index.md` that `plugins/disseminate/references/writing/` carries the installed plugin bundle copy

## 2. Update skills and README

- [x] 2.1 Update `plugins/disseminate/skills/draft-manuscript/SKILL.md` to reference `plugins/disseminate/references/writing/...` instead of `docs/writing/...`
- [x] 2.2 Update `plugins/disseminate/skills/submission-track/SKILL.md` to reference `plugins/disseminate/references/writing/reviewing-manuscripts.md` instead of `docs/writing/reviewing-manuscripts.md`
- [x] 2.3 Update `README.md` `disseminate` references line to include `references/writing/`

## 3. Verify

- [x] 3.1 Run `bin/install.sh` into a temporary target for both OpenCode and Claude Code; verify the writing guides are copied and installed `draft-manuscript`/`submission-track` skills contain rewritten bundle paths and zero `docs/writing/` paths
- [x] 3.2 Run `npm run spec:validate`, `tests/lint-plugins.py --strict`, `tests/lint-plugins-selftest.py`, `tests/check-bench-fixtures.py`, and `npm run paper:check`
