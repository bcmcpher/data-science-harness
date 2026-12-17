## MODIFIED Requirements

### Requirement: The toolbox provides one skill per tool

`plugins/liab-cli/` MUST provide a single `user-invocable: true` router skill (`liab-cli`) that
runs `scripts/check-tools.sh` and routes by tool to two references under
`skills/liab-cli/references/` (`pyinfra.md`, `forgejo.md`), preserving plan-by-default, explicit
apply confirmation, and the refusal to guess repository visibility.

#### Scenario: Planning a deployment

- **WHEN** the liab doer plans a Lab-in-a-Box deployment
- **THEN** `liab-cli` runs `scripts/check-tools.sh` and follows `references/pyinfra.md` in plan
  mode by default
