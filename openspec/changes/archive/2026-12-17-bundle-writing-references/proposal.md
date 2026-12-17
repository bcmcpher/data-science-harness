## Why

`disseminate/draft-manuscript` and `disseminate/submission-track` point to manuscript-craft guides
under `docs/writing/`. `bin/install.sh` installs only plugin directories (`plugins/<name>/`),
copying each plugin's `references/` bundle and rewriting `plugins/` paths inside installed
`SKILL.md` files. Any path pointing to `docs/writing/` does not exist in an installed project or an
isolated evaluation session (such as `wikiskill`).

## What Changes

- **Bundle the five manuscript-craft guides under `plugins/disseminate/references/writing/`**:
  `index.md`, `article-anatomy.md`, `prose-craft.md`, `reviews-and-meta-analyses.md`, and
  `reviewing-manuscripts.md` (mirroring `docs/writing/`, which remains in place for repository
  documentation links).
- **Point `disseminate` skills at the bundled paths**: update `disseminate/draft-manuscript` and
  `disseminate/submission-track` to reference `plugins/disseminate/references/writing/...` so
  `bin/install.sh` rewrites them to the installed bundle location automatically.
- **Note the mirror relationship** in `docs/writing/index.md` and `plugins/disseminate/references/writing/index.md`.
- **Update `README.md`** `disseminate` references line to mention `references/writing/`.

**Not in this change:** adding the new writing/review skills or `manuscript` sub-agent sketched in
`docs/writing/SPEC.md` (`draft-review`, `draft-meta-analysis`, `review-manuscript`, `polish-prose`);
removing `docs/writing/`.

## Capabilities

### New Capabilities

_None._

### Modified Capabilities

- `disseminate`: manuscript-craft guides are bundled under `plugins/disseminate/references/writing/`
  so installed copies of `disseminate` skills resolve them directly.

## Impact

- New: `plugins/disseminate/references/writing/{index,article-anatomy,prose-craft,reviews-and-meta-analyses,reviewing-manuscripts}.md`
- Modified: `plugins/disseminate/skills/draft-manuscript/SKILL.md`,
  `plugins/disseminate/skills/submission-track/SKILL.md`, `docs/writing/index.md`, `README.md`
- No plugin, skill, or agent count changes.
