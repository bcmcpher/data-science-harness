## MODIFIED Requirements

### Requirement: Manuscript drafting fills only what provenance supports

`disseminate/draft-manuscript` MUST scaffold an IMRaD structure for a product and fill the Methods,
data-availability, and provenance sections from the DataLad history and the ledger. It MUST NOT
invent results, statistics, or citations; missing evidence MUST be flagged instead. Its structural
and prose-craft prompts MUST reference the manuscript-craft guides bundled under
`plugins/disseminate/references/writing/`, so installed copies resolve them without needing the
source repository.

#### Scenario: Methods are generated

- **WHEN** a manuscript is scaffolded for a product
- **THEN** the Methods and data-availability text traces to recorded runs and ledger fields, and the
  scientific argument is left for the author

#### Scenario: Evidence is missing

- **WHEN** a section would require a number that provenance does not supply
- **THEN** the gap is flagged in the draft rather than filled with a plausible value

#### Scenario: Skill is installed into another project

- **WHEN** `bin/install.sh` installs `disseminate` into a target project
- **THEN** the writing guides are copied into the installed plugin bundle and the installed
  `draft-manuscript` skill points at that installed path rather than `docs/writing/`
