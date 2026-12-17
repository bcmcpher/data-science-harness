---
name: archive-cli
description: >
  Deposits tagged dataset or product versions to external archives (Zenodo, OSF via datalad-osf, or
  a DataCite repository prefix), mints persistent DOIs, writes RelatedIdentifier relations onto the
  owning archive record, and looks up or resolves DOIs. Trigger on "deposit to Zenodo", "mint a
  Zenodo DOI", "publish on Zenodo", "upload to the Zenodo sandbox", "deposit to OSF", "mint an OSF
  DOI", "create an OSF project", "mint a DataCite DOI", "add a related identifier", "does this DOI
  resolve", "what does this DOI link to", or /archive-cli. Runs scripts/check-readiness.sh first and
  routes by backend to internal references while enforcing never-fabricate, confirm-before-publish,
  and relate-merge rules.
argument-hint: '<zenodo|osf|datacite> [check|deposit|mint|relate|lookup|resolve] [options]'
user-invocable: true
disable-model-invocation: false
allowed-tools: Read, Bash, Grep
---

# Skill: archive-cli

One context-driven router for the archive toolbox. Publishing a deposit or minting a DOI is
irreversible, and a fabricated DOI is worse than none: **mint, look up, or report `unminted` — never
invent an identifier.**

## Step 1: Check readiness offline (for writes)

For `deposit`, `mint`, or `relate`, run the offline readiness check first (lookups and DOI
resolution need no credentials and skip this check):

```bash
bash ${CLAUDE_PLUGIN_ROOT}/scripts/check-readiness.sh <osf|zenodo|datacite>
```

Exit 0 means ready. Exit 1 prints `result: unminted` and the missing extension/credentials with an
`enable:` hint — **stop and report `unminted` (or `ledger-only` for `relate`)** rather than
proceeding on a placeholder.

## Step 2: Route by backend and operation

For deposits on a DataLad dataset (when backend is `auto`), prefer OSF → Zenodo → DataCite. For
`relate`, route strictly to the backend that **owns the source DOI** (DataCite rejects writes from
any other repository):

| Backend | Ownership / Scope | Reference |
|---|---|---|
| **Zenodo** | Deposit tagged archive (`newversion` if product already has a Zenodo DOI), publish, edit/relate on `10.5281/zenodo.*` (sandbox `10.5072/zenodo.*`) | `${CLAUDE_PLUGIN_ROOT}/skills/archive-cli/references/zenodo.md` |
| **OSF** | Create `datalad-osf` sibling, push tagged state, make public + mint `10.17605/OSF.IO/*` DOI (relations are `ledger-only`) | `${CLAUDE_PLUGIN_ROOT}/skills/archive-cli/references/osf.md` |
| **DataCite** | Draft/publish DOI under `$DATACITE_PREFIX/`, GET-then-merge `relatedIdentifiers` under `$DATACITE_PREFIX/`, and **unauthenticated `lookup` / `resolve` for any DOI** | `${CLAUDE_PLUGIN_ROOT}/skills/archive-cli/references/datacite.md` |

## Constraints (held across every backend)

- **Never fabricate or guess a DOI**, and never report Zenodo `prereserve_doi`, a draft DOI, or a
  constructed node ID as a minted DOI.
- **Deposit only an already-tagged, clean state.** Never create, move, or delete tags, and never
  commit — the planner updates the ledger and runs `datalad save`.
- **Confirm before every irreversible action** (publishing a deposition, making an OSF project
  public and minting, making a DataCite DOI findable, or republishing after editing relations).
- **Preserve existing relations on `relate`**: GET first, merge without dropping existing entries or
  duplicating identical ones (and on Zenodo, strip `doi` and `prereserve_doi` before PUT). Any
  source DOI without a write path (including OSF) returns `result: ledger-only`, not `failed`.
- **Never echo, log, or commit tokens or passwords**; pass credentials via `umask 077` temp header
  or netrc files, never inline on a command line.
- Use sandbox / test endpoints (`sandbox.zenodo.org`, `api.test.datacite.org`) for every test.
