## ADDED Requirements

### Requirement: The compendium toolbox routes build jobs through one router skill

`plugins/compendium-cli/` MUST provide a single `user-invocable: true` router skill
(`compendium-cli`) that runs `scripts/check-tools.sh` and routes by job to four references under
`skills/compendium-cli/references/` (`myst.md`, `jupyter-book.md`, `repo2data.md`,
`mcp-scaffold.md`), preserving every refusal and provenance-verification rule.

#### Scenario: A MyST article build is requested

- **WHEN** the compendium doer scaffolds or builds an executable article
- **THEN** it loads `compendium-cli` and `references/myst.md`, checks tool availability, and
  reports warnings rather than treating exit 0 alone as clean
