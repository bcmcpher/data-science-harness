# process

## Purpose

The workflow-plane plugin for running established neuroimaging pipelines — fMRIPrep, MRIQC, and
their peers — on a dataset's BIDS data. It exists as its own step because a pipeline run is the
sharpest case of the harness's central rule: nipoppy knows how to build the invocation, but only
the planner may execute it, under `datalad run`, so the derivatives that result are reachable from the raw data by
`datalad rerun`. Provides `run-pipeline`.
## Requirements
### Requirement: Pipeline invocations are constructed by the nipoppy doer

`process/run-pipeline` MUST determine the pipeline, its version, and the participant scope, then
delegate command construction to the nipoppy doer. It MUST NOT assemble the invocation itself.

#### Scenario: An fMRIPrep run is requested

- **WHEN** a user asks to run fMRIPrep on a dataset
- **THEN** the nipoppy doer returns the constructed command with explicit inputs and outputs

#### Scenario: The pipeline version is unspecified

- **WHEN** no version is given
- **THEN** the skill asks rather than defaulting silently, because the version is part of the
  provenance record

### Requirement: Pipelines execute only through datalad run

The constructed command MUST be executed by the planner itself under `datalad run` on a clean tree,
never bare.

#### Scenario: A pipeline completes

- **WHEN** the run succeeds
- **THEN** the derivatives are recorded as outputs of a run commit and the run is replayable

#### Scenario: A pipeline fails

- **WHEN** the run returns non-zero
- **THEN** the failure is surfaced, nothing is committed as if it had succeeded, and partial
  derivatives are not registered as outputs

### Requirement: Completion is tracked and logged

After a successful run, `process/run-pipeline` MUST record processing status through the nipoppy
doer and save it with `datalad save` in a commit whose message names the pipeline, version, and
scope, and carries `DSH-Op: run-pipeline` and `DSH-Stage` lines, with a `DSH-Binding` line for the
pipeline named in the nipoppy doer's result.

#### Scenario: Recording what was processed

- **WHEN** processing finishes
- **THEN** the tracked status and the recording commit's message agree on which participants were
  processed with which pipeline version

### Requirement: Pipeline runs capture resource usage when duct is available

`process/run-pipeline` SHALL ask, in words, for the pipeline run to capture resource usage when
duct is available, following the `datalad` skill's run reference, and SHALL carry duct's binding
on the run commit beside the nipoppy doer's. It SHALL NOT quote a duct command line. It SHALL NOT
wrap a run submitted to a scheduler, because duct would measure only the submission.

#### Scenario: A local fMRIPrep run with duct installed

- **WHEN** the pipeline runs locally under Apptainer and duct is on `PATH`
- **THEN** the run commit contains the run's duct logs under `.duct/logs/run-pipeline/` and a
  `DSH-Binding: datalad-cli/duct@<version>` line, and the report names the log directory

#### Scenario: A scheduler submission

- **WHEN** the nipoppy doer returns a command that submits to a cluster scheduler
- **THEN** the command is run under `datalad run` without the duct wrap

#### Scenario: The planner body is linted

- **WHEN** `tests/lint-plugins.py` reads `process/run-pipeline`
- **THEN** no span in its body starts with `duct` or `con-duct`

