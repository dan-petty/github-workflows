# Design

## Context
Each check job of `ci.yml` that has a path filter runs only for the files of its own pull request or push (job `changes`). So a later push run repeats a check of a cancelled push run only when its own commits change a file of the same filter.

## Decisions
- **A run of a pull request shares a group with each other run of that pull request.** The group holds the number of the pull request, and `cancel-in-progress` is true for the event `pull_request`.
- **Each other run has a group of its own.** The events `push` and `workflow_dispatch` have no pull request, so the group holds `github.run_id`, which is unique for each run. No run waits, and no run cancels another one. GitHub documents this fallback to the run ID ([GitHub docs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency), "Using a fallback value").
- **The block has the form of `ci.yml` of dan-petty/dreamscaper**, so that repositories keep one form. Its push runs 46550967456 and 46551003602 of 2026-12-01 started 17 seconds apart, ran at the same time and both succeeded.

## Rejected alternatives
- `cancel-in-progress: false` with the group `ci-${{ github.ref }}`: by default GitHub still cancels a pending run of the group when a newer run enters it (GitHub docs). So the second of three close pushes loses its run.
- `queue: max` with one group for `main`, which keeps up to 100 pending runs: actionlint 1.7.12 of `mise.lock` refuses it with `unexpected key "queue" for "concurrency" section`, so `Workflows / Lint` fails, and 1.7.12 is the newest release (rhysd/actionlint#654 is open). GitHub also refuses it with `cancel-in-progress: true`. The runs only read, so they have no reason to wait for each other.
- A group with `github.sha` for each push: a push run and a manual run of one commit then share a group.
- A group with `github.ref` for the event `pull_request` and `github.run_id` for each other event: it gives the same runs with a longer expression and a second form beside the one of dan-petty/dreamscaper.
- The form of `image.yml` of dan-petty/devtools, which gives only a push to `main` its own group: its tag runs, and its scheduled and manual runs on `main`, publish an image, so they share the group of their ref. No run of `ci.yml` publishes, and with that form a newer manual run cancels a pending manual run of the same ref.
- No concurrency block: an older run of a pull request then runs to its end for a commit that no longer is the head.
- A test that reads the workflow: `openspec/config.yaml` does not take a test that reads a value of a workflow as proof.

## Risks
- A push run reports the checks of its own push only. When a check fails for one commit, the `CI gate` of a later commit that does not touch its files can succeed. The failed run stays on its commit.
- Push runs can end in another order than their commits.
