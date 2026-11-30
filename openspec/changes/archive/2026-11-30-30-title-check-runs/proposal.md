# Proposal: stop the cancelled run of the title check

## Why
The job `semantic-title` of `pr-title.yml` sets a concurrency group with `cancel-in-progress: true` (#30). Renovate can push a commit and change the title of a pull request at the same time, so two runs start for one head commit, and the second run cancels the first run. The cancelled check run stays on the head commit beside the run that passed. Renovate merges a pull request only when each check run is `success`, `neutral` or `skipped`, so it does not merge that pull request.

## What Changes
- `.github/workflows/pr-title.yml` sets no concurrency group. Each event of a pull request gets a complete run. The header comment gives the reason.
- `README.md`, "Call the reusable workflows", tells that only `release.yml` sets the concurrency of its job, and that `pr-title.yml` and its caller set none.
- No test reads the workflow: `openspec/config.yaml` takes a validator command or a live check as the proof of a workflow scenario. The criterion of the issue that asks for a test in `tests/` is not delivered.

## Capabilities
- `pr-title-runs` (new): no later event of a pull request cancels a run of the title check.

## Impact
- The check keeps the name `PR title / Semantic PR title`, so no ruleset changes.
- Events that come close together give one complete run each, where one run replaced the other before.
- No input of the workflow changes. A caller gets the change with the release that holds it, and the type is `fix`.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30:
- `.github/workflows/pr-title.yml` of `main` at 572fd6a sets `concurrency` on `jobs.semantic-title` with `cancel-in-progress: true`. `pr-title-caller.yml` and `templates/repository/.github/workflows/pr-title.yml.jinja` set none.
- The head commit 6737add06 of pull request 19 of this repository holds a `PR title / Semantic PR title` check run with the conclusion `cancelled` beside one with `success`. GitHub created the two runs 1 second apart. `GET /repos/dan-petty/github-workflows/commits/6737add06/check-runs` gives both, with the default filter and with `filter=all`.
- Renovate, `getBranchStatus` of `lib/modules/platform/github/index.ts` at 741a54a9f7bc: a branch with check runs is green only when each check run is `success`, `neutral` or `skipped`.
- [GitHub docs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency): a group cancels a pending run that a newer run replaces, and `cancel-in-progress: true` cancels the run in progress too.
- action-semantic-pull-request at its pinned commit 66e7292 (`src/index.js`) reads the pull request with the REST API, not from the event. So a run of an older event judges the title that the pull request has when the step runs.

## Existing Tool Considered
The fix deletes a key of the workflow, so it needs no tool and builds nothing. GitHub Actions itself decides when a run is cancelled. The change deletes the concurrency block of `jobs.semantic-title` and its comment.
