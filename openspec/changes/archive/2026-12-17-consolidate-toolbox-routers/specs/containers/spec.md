## MODIFIED Requirements

### Requirement: The toolbox is split by job, and each job owns one refusal

The `containers-cli` toolbox MUST provide a single `user-invocable: true` router skill
(`containers-cli`) that runs the offline runtime check (`scripts/check-runtimes.sh`) and routes by
job to five references under `skills/containers-cli/references/` (`dockerfile.md`,
`neurodocker.md`, `repronim-containers.md`, `oci-build.md`, `apptainer.md`), rather than
registering separate skills per binary or job, while keeping each job's refusal rules intact.

#### Scenario: A runtime is CLI-compatible with another

- **WHEN** a runtime such as Podman accepts the same commands as Docker
- **THEN** it is handled as a variant within the `oci-build.md` reference, not duplicated as a
  separate reference

#### Scenario: A caller asks which runtimes are usable

- **WHEN** the offline check is run
- **THEN** it reports each runtime as available or unavailable with a stated reason, and answers a
  request for an unknown tool as a usage error
