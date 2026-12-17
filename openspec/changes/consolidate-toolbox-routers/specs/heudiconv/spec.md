## MODIFIED Requirements

### Requirement: A heudiconv doer and toolbox exist as a separate capability

The harness SHALL provide a `heudiconv` doer plugin (`plugins/heudiconv/agents/heudiconv-doer.md`)
and a `heudiconv-cli` toolbox plugin with a single `user-invocable: true` router skill
(`heudiconv-cli`) routing by pass to three references under `skills/heudiconv-cli/references/`
(`inspect.md`, `heuristic.md`, `convert.md`), plus an offline check (`scripts/check-heudiconv.sh`)
for `heudiconv` and `dcm2niix`. The doer SHALL NOT pin a `model:`, because it writes files. BIDS
validation SHALL stay with the read-only bids doer.

#### Scenario: The lint reads the consolidated toolbox

- **WHEN** `tests/lint-plugins.py --strict` runs after consolidation
- **THEN** it reports no errors, `heudiconv` remains in the delegation targets, and `heudiconv-cli`
  registers one router skill
