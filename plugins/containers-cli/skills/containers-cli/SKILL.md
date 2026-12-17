---
name: containers-cli
description: >
  Turns a project's declared compute environments into pinned, rebuildable containers: writes
  Dockerfiles from pinned manifests, generates pinned Neurodocker recipes for named neuroimaging
  software, looks up ready-built images in ///repronim/containers, builds OCI images with Podman or
  Docker, and converts images to .sif for Apptainer/Singularity clusters. Trigger on "write a
  Dockerfile", "containerize this environment", "pin fMRIPrep", "neurodocker", "container with FSL",
  "ReproNim containers", "docker build", "podman build", "convert to sif", "apptainer",
  "singularity", or /containers-cli. Runs scripts/check-runtimes.sh first and routes by job to
  internal references while holding pinning and refusal rules; registration (datalad containers-add)
  and execution (containers-run) stay with the planner.
argument-hint: '<dockerfile|neurodocker|repronim-containers|oci-build|apptainer> [options]'
user-invocable: true
disable-model-invocation: false
allowed-tools: Read, Write, Bash, Grep, Glob
---

# Skill: containers-cli

One context-driven router for the containers toolbox. Every job below holds a pin or refusal that
prevents an image from running today and failing to rebuild a year later.

## The three environment kinds, and what pins each

A project has **several** compute environments, not one — an authored analysis environment beside
vendored pipeline images (fMRIPrep, QSIPrep, MRIQC) and derived images that add project scripts to a
standard base. Each is named, records the pipeline it serves, and is pinned by the rule for its
kind:

| Kind | What it is | What pins it |
|---|---|---|
| `authored` | built from a manifest the project owns (or `neurodocker.sh`) | the pinned manifest (or generating command + base digest + Neurodocker version) |
| `vendored` | a published pipeline image or ReproNim image | the image **`@sha256:` digest**, or the ReproNim subdataset commit + annex key |
| `derived` | a vendored base plus the project's own additions | the base **`@sha256:` digest** **and** a pinned manifest |

**A tag is not a pin.** Mutable tags such as `nipreps/fmriprep:23.2.0` or `debian:bookworm` can be
re-pushed; always resolve to `@sha256:…` or accept a user-supplied digest.

## Step 1: Check runtimes offline

Before reading manifests or building, run the offline runtime gate for the job(s) needed:

```bash
bash ${CLAUDE_PLUGIN_ROOT}/scripts/check-runtimes.sh [digest|oci|apptainer|neurodocker]
```

Exit 0 reports `available` (`found:` plus any `caveat:` — read caveats, e.g. rootful-only Docker);
exit 1 reports `unavailable` with `missing:` and `enable:` lines (stop rather than fabricating or
substituting an unpinned environment); exit 2 reports an unknown tool.

## Step 2: Classify the job and load its reference

Establish which named environment (and pipeline it serves) the request acts on — never default
silently when a project has several. Then load the matching job reference and follow it completely:

| Job | When to route here | Reference |
|---|---|---|
| **Dockerfile from manifest** | Translate a declared `authored`, `vendored`, or `derived` environment into a Dockerfile; check pins | `${CLAUDE_PLUGIN_ROOT}/skills/containers-cli/references/dockerfile.md` |
| **Neurodocker recipe** | Request names neuroimaging software (`FSL`, `ANTs`, `MRtrix3`, `AFNI`, …) rather than a manifest | `${CLAUDE_PLUGIN_ROOT}/skills/containers-cli/references/neurodocker.md` |
| **ReproNim catalog lookup** | Before building a vendored/derived BIDS app or neuroimaging image, check `///repronim/containers` (metadata only) | `${CLAUDE_PLUGIN_ROOT}/skills/containers-cli/references/repronim-containers.md` |
| **OCI build** | Build a Dockerfile with Podman (preferred, rootless) or Docker and report runtime + rootless status | `${CLAUDE_PLUGIN_ROOT}/skills/containers-cli/references/oci-build.md` |
| **Apptainer / Singularity `.sif`** | Convert an OCI image or `.def` to `.sif`, verify with `inspect` + `exec … true`, return `containers-add` | `${CLAUDE_PLUGIN_ROOT}/skills/containers-cli/references/apptainer.md` |

## Constraints (held across every job)

- **Never choose packages or invent versions.** Translate what the project committed (`dockerfile`)
  or what the user/planner explicitly versioned (`neurodocker`).
- **Never accept a mutable tag as a pin** and **never emit an unpinned install step into a derived
  image**. Distinguish unpinned manifests from over-pinned `conda env export` build strings.
- **Never fetch ReproNim annex content or leave a temporary clone behind** during catalog lookup;
  return DataLad commands for the planner.
- **Never silently fall back between Docker and Podman, add `sudo`, or loosen pins** to make an OCI
  build pass.
- **Never use `docker-daemon://` with Apptainer.** Always go via `docker save` / `podman save` →
  `docker-archive://`, verify with `apptainer inspect` and `exec … true`, and keep verified-here
  separate from transferred-to-cluster.
- **Never register, run, or commit.** `datalad containers-add`, `containers-run`, and `datalad save`
  belong to the planner.
