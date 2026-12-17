## MODIFIED Requirements

### Requirement: The toolbox provides one skill per archive backend

`plugins/archive-cli/` MUST provide a single `user-invocable: true` router skill (`archive-cli`)
that runs `scripts/check-readiness.sh` and routes by backend to three references under
`skills/archive-cli/references/` (`zenodo.md`, `osf.md`, `datacite.md`), preserving every
readiness gate, relate-merge rule, and refusal.

#### Scenario: A Zenodo deposit is requested

- **WHEN** the archive doer deposits to Zenodo
- **THEN** `archive-cli` checks readiness via `scripts/check-readiness.sh zenodo` and follows
  `references/zenodo.md`
