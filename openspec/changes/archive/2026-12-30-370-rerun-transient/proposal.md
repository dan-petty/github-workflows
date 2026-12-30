# Proposal: A reusable workflow that runs a temporary failure again, one time

## Why

A check can fail for a cause outside the change, such as a registry that does not answer (#370). A person or an agent must then read the log and start the job again. In the runs of 6 repositories from 2026-12-16 to 2026-12-30, 56 of 453 first attempts that failed on a pull request had only temporary causes.

## What Changes

- Add `scripts/rerun-transient.sh` and its test.
- Add `.github/workflows/rerun-transient.yml` with the inputs `run-id`, `gate-jobs`, `dry-run` and `runs-on`.
- Add `.github/workflows/rerun-transient-caller.yml`, which covers the checks of this repository.
- Add the workflow to `README.md` and its test to `ci.yml`.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-rerun-transient`: the reusable workflow `rerun-transient.yml`.

### Modified Capabilities

None.

## Impact

- A caller grants `actions: write` and `pull-requests: write` to one job. The job runs no code of the pull request.
- Each other repository adds its own caller after the release.

## Feasibility

- `--classify` ran on the saved logs of these 453 runs. It selects 56 for a new attempt. It leaves each run whose log shows a failed test or policy.
- A dry run on two failed pull requests with a real fault, and on one whose jobs GitHub did not start, leaves all three.
- GitHub gives `run_attempt` in the REST API and in the event `workflow_run`, so the limit of one new attempt needs no store.
- Not proven before the merge: GitHub starts a workflow with the event `workflow_run` only from the default branch.

## Existing Tool Considered

- `hugoh/rerun-transient-failures` (MIT) has the same purpose. Its repository is archived, with 0 stars, and it would run here with a token that can write. It also searches the whole log of a failed step, so a test that prints `HTTP 503` gets a new attempt.
- Actions that run each failed job again do not read the cause.
- This change uses the GitHub CLI and the endpoint `rerun-failed-jobs`. Its cost is one script of about 200 lines with its test, no model tokens, and less than 1 minute of runner time for each failed run. The change deletes no internal code.
