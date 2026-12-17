---
name: liab-cli
description: >
  Plans and applies declarative Lab-in-a-Box self-hosted infrastructure via pyinfra and creates or
  inspects repositories on an already-running Forgejo (or Gitea) instance for DataLad sibling
  serving. Trigger on "pyinfra", "deploy the infrastructure", "show me the deployment plan", "lab in
  a box deploy", "self-host this", "create the repo on our Forgejo", "make a repository on the lab
  git host", "is our Forgejo reachable", or /liab-cli. Runs scripts/check-tools.sh first and routes
  to internal references while enforcing plan-by-default (--dry), explicit host-naming apply
  confirmation, and refusal to guess repository visibility.
argument-hint: '<pyinfra|forgejo> [check|plan|apply|probe|create-repo] [options]'
user-invocable: true
disable-model-invocation: false
allowed-tools: Read, Bash, Grep, Glob
---

# Skill: liab-cli

One context-driven router for the Lab-in-a-Box toolbox. Mistakes here affect a remote machine or a
self-hosted repository rather than a local git working tree: **plan by default, require explicit
target/visibility confirmation, and never improvise ad hoc host setup.**

## Step 1: Check tools offline

Run the offline check before reading inventories or calling a Forgejo API:

```bash
bash ${CLAUDE_PLUGIN_ROOT}/scripts/check-tools.sh <pyinfra|forgejo>
```

Exit 0 means the client (and for `forgejo`, a token) is present — it contacts no host. Exit 1
prints `unavailable` with `missing:` and `enable:` lines; stop and report rather than falling back
to ad hoc `ssh` commands.

## Step 2: Route by tool

Standing up infrastructure and creating repositories on a running instance are deliberately split:

| Tool | Scope | Reference |
|---|---|---|
| **pyinfra** | Plan (`--dry`, default) and apply declarative host infrastructure (`inventory.py`, `deploy.py`) — including standing up Forgejo itself | `${CLAUDE_PLUGIN_ROOT}/skills/liab-cli/references/pyinfra.md` |
| **Forgejo** | Probe an **already-running** Forgejo/Gitea instance, check or create a repository with explicit visibility, and report clone URLs for the planner's `datalad siblings` | `${CLAUDE_PLUGIN_ROOT}/skills/liab-cli/references/forgejo.md` |

## Constraints (held across both tools)

- **Plan by default (`--dry`).** Never apply without a prior plan and an explicit instruction where
  the operator names the target host(s) back; never apply from a non-interactive session; never
  retry a failed apply automatically.
- **Never install or configure Forgejo via ad hoc shell** — instance setup belongs in `pyinfra`.
- **Never guess repository visibility (`private` vs. `public`)**, never create a repository on an
  unnamed instance, and never overwrite or delete an existing repository.
- **Never claim `working` on a green deploy or created repo.** Only a planner-run `datalad get`
  retrieving annexed content from the self-hosted remote earns `working`.
- **Never print secrets** (SSH keys, passwords, `FORGEJO_TOKEN`) and **never commit or register
  DataLad siblings here** — the planner owns `datalad save`, `datalad siblings`, and `datalad get`.
