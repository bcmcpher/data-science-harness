## MODIFIED Requirements

### Requirement: The toolbox provides one skill per tool

`plugins/annotate-cli/` MUST provide a single `user-invocable: true` router skill (`annotate-cli`)
that runs the offline per-backend check (`scripts/check-backends.sh`) and routes by backend to four
references under `skills/annotate-cli/references/` (`bagel-cli.md`, `pynidm.md`, `reproschema.md`,
`snomed-lookup.md`), preserving each backend's validation-vs-lookup distinction and refusal rules.

#### Scenario: A single backend is invoked

- **WHEN** the annotate doer or user requests Neurobagel phenotypic graph generation
- **THEN** `annotate-cli` checks `bagel` via `scripts/check-backends.sh` and follows
  `references/bagel-cli.md` without failing on unrelated backends
