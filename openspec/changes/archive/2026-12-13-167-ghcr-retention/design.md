# Design

## Decisions

- **The workflow has one job with one step.** The step runs the action and nothing else, so each behavior of
  the retention is a behavior of the action, which the maintainers keep.
- **The token is `github.token` of the caller.** A called workflow gets the `github.repository` of its caller, so
  the action changes only the packages that the token of the caller can reach. The workflow sets
  `permissions: {}` and the job asks for `packages: write` only.
- **Each input goes to the action input of the same name.** The names of the inputs of the workflow are those
  of the action, so a caller reads the documentation of the action for the meaning of each value.
- **The boolean inputs default to `false`.** The action reads the string `false` as a set value, so the action
  makes no deletion that the caller does not ask for. `dry-run` defaults to `false`, as the action does.
- **The string inputs default to the empty string.** The action reads an empty input as not set.
- **The input `runs-on` is the same as in the other workflows.** Empty selects `ubuntu-26.04`.
- **The job does not run in the devtools image.** The action runs on Node.js, which the GitHub-hosted runner
  holds, and the job calls no tool of the image.
- **No call in `ci.yml`.** A call would delete package versions of this repository. `tests/test-ghcr-retention.sh`
  checks the file offline, and `actionlint` and `zizmor` check it in the job Workflows.

## Rejected alternatives

- **A composite action that wraps `dataaxiom/ghcr-cleanup-action`.** The owner decided on 2026-12-01 not to use
  wrapper-only actions.
- **A script that calls the GitHub API to delete package versions.** `dataaxiom/ghcr-cleanup-action` already
  covers the tag filter, the age filter, orphaned and ghost images, and the dry run. A script costs code to keep
  and to fix for each of them.
- **Each caller runs the action in a workflow of its own.** The owner decided on 2026-12-01 that a workflow
  with an external action lives in this repository.
