## Context

`bin/install.sh` copies each plugin's `references/` directory into
`<target>/dsh/plugins/<plugin>/references/` and rewrites `plugins/` references inside installed
`SKILL.md` copies to `<target>/dsh/plugins/`. It does not copy `docs/`. This is why
`govern/stamped-assess` reads `plugins/govern/references/stamped.md` while `docs/stamped.md` stays
in `docs/` for repository readers.

## Decisions

**D1. Bundle the five craft guides under `plugins/disseminate/references/writing/`, keep
`docs/writing/` for repo docs.** `docs/writing/index.md` is cited by
`openspec/specs/literature-record/spec.md`, `docs/references/index.md`, `docs/funding/catalyst-fit.md`,
and `paper/main.md`. Keeping `docs/writing/` avoids breaking repository links while placing the
shipped copy under `plugins/disseminate/references/writing/` makes installed bundles self-contained.
`SPEC.md` is a design note, not a runtime craft guide, so it stays in `docs/writing/` only.

**D2. Use `plugins/disseminate/references/writing/...` paths in skills.** Matches
`plugins/disseminate/references/equator-guidelines.md` in `reporting-checklist` so `bin/install.sh`
rewrites the paths automatically for both OpenCode and Claude Code installs.
