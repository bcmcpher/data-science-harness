## 1. Add four manuscript writing & review skills (`plugins/disseminate/skills/`)

- [ ] 1.1 Create `plugins/disseminate/skills/draft-review/SKILL.md` (`plane: workflow`, `stamped: [M]`) loading `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` and `prose-craft.md`, enforcing idea-organized structure, explicit thesis, search reporting, four-conclusion framing, counterexample pass, and `datalad save` with `DSH-*` lines
- [ ] 1.2 Create `plugins/disseminate/skills/draft-meta-analysis/SKILL.md` (`plane: workflow`, `stamped: [M, A]`) loading `plugins/disseminate/references/writing/reviews-and-meta-analyses.md` and `article-anatomy.md`, enforcing PROSPERO registration prompt, PRISMA flow/metadata tables, whole-brain & single-space checks, CBMA convergence-vs-magnitude caveat, NiMARE/Neurosynth Compose hook, and `datalad save` with `DSH-*` lines
- [ ] 1.3 Create `plugins/disseminate/skills/review-manuscript/SKILL.md` (`plane: workflow`, `stamped: [M]`) loading `plugins/disseminate/references/writing/reviewing-manuscripts.md` and the three anatomy/craft/review guides, producing a read-only section-organized numbered critique (major vs. minor, rationale + fix, revision potential, COI/confidentiality guardrails)
- [ ] 1.4 Create `plugins/disseminate/skills/polish-prose/SKILL.md` (`plane: workflow`, `stamped: [M]`) loading `plugins/disseminate/references/writing/prose-craft.md`, running a two-pass macro→micro clarity pass on a selected passage while preserving all numbers, citations, terminology, and claim strength

## 2. Add the `manuscript` sub-agent and update `reporting-checklist`

- [ ] 2.1 Create `plugins/disseminate/agents/manuscript.md` (`tools: Read, Edit, Write, Grep, Glob`, no `model:` pin) with Author mode and Reviewer mode loading all five guides under `plugins/disseminate/references/writing/` and enforcing no-fabrication and no-analysis/no-commit boundaries
- [ ] 2.2 Update `plugins/disseminate/skills/reporting-checklist/SKILL.md` and `plugins/disseminate/references/equator-guidelines.md` to document Müller et al. (2018) Table 1 (`doi:10.1016/j.neubiorev.2017.11.012`) as an unbundled neuroimaging meta-analysis companion (CC BY-NC-ND 4.0) alongside bundled `PRISMA 2020` and `COBIDAS`
- [ ] 2.3 Register all four new skills and `./agents/manuscript.md` in `plugins/disseminate/.claude-plugin/plugin.json`

## 3. Routing fixtures, docs, and verification

- [ ] 3.1 Add four routing tasks (`disseminate-review`, `disseminate-meta-analysis`, `disseminate-peer-review`, `disseminate-polish`) to `bench/tasks/routing-lifecycle.yaml`
- [ ] 3.2 Update counts and descriptions in `.claude-plugin/marketplace.json`, `README.md`, `docs/motivation.md`, `docs/funding/catalyst-fit.md`, `docs/roadmap.md`, `docs/writing/SPEC.md`, and `paper/main.md` (46 → 50 skills: 41 planner + 9 toolbox; 9 → 10 agents)
- [ ] 3.3 Verify `bin/install.sh` installs the four skills, `agents/manuscript.md`, and `references/writing/` cleanly for both OpenCode and Claude Code (with all paths rewritten and no `model:` emitted for `manuscript`)
- [ ] 3.4 Run `npm run spec:validate`, `.venv/bin/python tests/lint-plugins.py --strict`, `.venv/bin/python tests/lint-plugins-selftest.py`, `.venv/bin/python tests/check-bench-fixtures.py`, and `npm run paper:check`
