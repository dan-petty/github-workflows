# Proposal: A reusable GHCR retention workflow

## Why

Issue #167. A repository that builds container images keeps each untagged image and each attestation tag
for ever, and the registry grows. dan-petty/devops-cli needs one daily retention job for 4 packages. The owner
decided on 2026-12-01 that each workflow that uses an external GitHub action lives in this repository as a
reusable workflow, also when it has one caller. This repository has no retention workflow.

## What Changes

- Add `.github/workflows/ghcr-retention.yml` with `on: workflow_call`. Its one job runs
  `dataaxiom/ghcr-cleanup-action`, pinned to a commit SHA with the version in a comment, so Renovate updates it.
- The workflow takes the inputs `packages` (required), `delete-untagged`, `delete-tags`, `older-than`,
  `exclude-tags`, `delete-orphaned-images`, `delete-ghost-images`, `dry-run` and `runs-on`. It passes each of
  the first eight to the action input of the same name.
- The job uses the token of the caller. The caller grants `packages: write`.
- Add `tests/test-ghcr-retention.sh`, which the job Changes output of `ci.yml` runs.
- Add a section with a caller example to `README.md`.
- This repository calls the workflow in no job of `ci.yml`: a call would delete package versions of this
  repository. The check after the release is a call of dan-petty/devops-cli with `dry-run: true`.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-ghcr-retention`: the reusable workflow `ghcr-retention.yml`.

### Modified Capabilities

None.

## Impact

- Code: `.github/workflows/ghcr-retention.yml`, `.github/workflows/ci.yml`, `tests/test-ghcr-retention.sh`,
  `README.md`. A caller sees no change until it calls the workflow.

## Feasibility

- `git ls-remote https://github.com/dataaxiom/ghcr-cleanup-action refs/tags/v1.3.0` gives the commit
  `ac45a8c04b1eb4b27974ca79a0a74f344c93664b`. The tag has no `^{}` line, so it is a commit and not a tag object.
- `action.yml` of v1.3.0 holds each input that the change names: `packages`, `delete-untagged`, `delete-tags`,
  `older-than`, `exclude-tags`, `delete-orphaned-images`, `delete-ghost-images` and `dry-run`. It also holds
  `token`, with the default `${{ github.token }}`. It runs on `node24`.
- `dist/index.js` of v1.3.0 reads each boolean input with `getBooleanInput` only when the input is not empty. So
  the string `false` is a set value: with `delete-untagged: false`, the action does not delete untagged images
  by default. The default `false` of the workflow input thus gives a predictable result, and the README says so.
- `older-than` is parsed with `human-interval`, and a value with no unit is an error, so the README example
  uses `30 days`.
- `actionlint`, `zizmor --offline .github/` and `yamllint --strict` report no finding on the new workflow.
- The check after the release needs a package of a caller: the caller of
  dan-petty/devops-cli#4816 runs the workflow with `dry-run: true` and reads that the log lists no `v*`, `latest`
  or `buildcache` tag. This step is outside this pull request.

## Existing Tool Considered

`dataaxiom/ghcr-cleanup-action` (BSD-3-Clause, release v1.3.0 of 2026-11-22, maintained) does the whole
retention: it filters by tag and age, it removes orphaned and ghost images, and it has a dry-run mode. The change
adopts it and builds no deletion code. A composite action that only wraps it is rejected: the owner decided on
2026-12-01 not to use wrapper-only actions. The change deletes no internal code.
