# Proposal

## Why

The release v0.3.1 of #37 does not exist, because the App token of release.yml lacks the workflows permission when the tagged commit differs from main in a workflow file.

## What Changes

- Add `permission-workflows: write` to the token step of `.github/workflows/release.yml`, with a comment that says why the token needs it. This loosens the token permissions by one scope.
- Record the cause: the create-release endpoint needs the workflows permission when the tagged commit 4385ffd adds or changes a file under `.github/workflows/` compared with `main`.
- No spec delta: every changed path is under `.github/workflows/`, so the check refuses a delta.
- A person grants Workflows read and write to the release App, and re-runs the Release workflow on main. This step is not code.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None.

## Impact

- Code: `.github/workflows/release.yml`

## Feasibility

- Premise checked with `search_code` for `permission-` in `.github/workflows`: it showed `.github/workflows/release.yml:125: permission-contents: write`, `.github/workflows/release.yml:126: permission-issues: write` and `.github/workflows/release.yml:127: permission-pull-requests: write`. No `permission-workflows` input exists, so the token cannot get the permission.
- Probes: `The path `.github/workflows/release.yml` is a file of the staging commit.` and `The path `.github/workflows/release-caller.yml` is a file of the staging commit.`
- The issue cites the serial runs of the caller, so no retry job is planned. The text of `.github/workflows/release.yml: group: github-workflows-release-${{ github.ref }}` in the context shows `cancel-in-progress: false` on the release job.
- The cause comes from the endpoint note of the GitHub docs, cited in comment 2 of the issue. The run logs were not read, so the failed runs 46468936924 and 46468946126 are not checked here.
- The repository has no `devops` program. `search_code` for `mise exec -- actionlint` showed `README.md:413:| Workflows / Lint | `mise exec -- actionlint`, ...`, so the check is the mise commands `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/workflows/`. No `uv run devops` command exists here, so the group has a `process` and no `verify`.
- The plan calls no function. Programs of the process: `mise`, `actionlint` and `zizmor`, run on a workstation or in the CI job `Workflows / Lint` with a checkout of the repository as precondition. The live proof needs a network and a person: re-run the Release workflow after the grant.
- Whether `actions/create-github-app-token` v3.4.0 accepts `permission-workflows` is not checked in this run. The action takes one `permission-<name>` input for each App permission, and actionlint reports an unknown input if it does not.

## Existing Tool Considered

googleapis/release-please-action stays the release tool, with actions/create-github-app-token for the token. The change builds no code and deletes no internal code.

## Dependencies

None.
