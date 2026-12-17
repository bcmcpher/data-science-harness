## MODIFIED Requirements

### Requirement: The nipoppy toolbox is split by command class

`plugins/nipoppy-cli/` MUST provide a single `user-invocable: true` router skill (`nipoppy-cli`)
with an `argument-hint` and scoped `allowed-tools` that checks the installed CLI and study state,
routes by topic to references under `skills/nipoppy-cli/references/` (`study-setup.md`,
`curation.md`, `pipelines.md`, `hpc.md`), and explicitly defines the handling rule for each of the
four command classes the nipoppy doer distinguishes — read-only queries, bookkeeping writes,
dataset-mutating computations, and setup declarations — rather than restating them per verb.

#### Scenario: A mutating command is constructed

- **WHEN** the doer is asked for a `process` invocation
- **THEN** it follows `nipoppy-cli`'s mutating-class rule and `pipelines.md` reference, previews
  with `--simulate`, and returns the command for the planner to execute under `datalad run`

#### Scenario: A read-only command is run

- **WHEN** `status` is requested
- **THEN** the doer follows `nipoppy-cli`'s query-class rule and may run it directly

#### Scenario: A command writes derived state without producing data

- **WHEN** `track-curation` or `track-processing` is requested
- **THEN** the doer follows `nipoppy-cli`'s bookkeeping-class rule, runs it directly, and hands the
  save back as a checkpoint including the status symlink, backing directory, and `logs/nipoppy/`

### Requirement: The doer's classification rule points at the toolbox

The nipoppy doer MUST point each command class at the `nipoppy-cli` router skill and its topic
references, so the classification and CLI syntax stay documented in one place rather than restated
per verb in the doer.

#### Scenario: A new nipoppy command appears

- **WHEN** a command not yet covered is requested
- **THEN** the doer reports which class it believes the command falls into and asks the planner
  before executing anything that could mutate the dataset
