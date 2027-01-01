# Update the dev container images once a week

## Why

devtools publishes the images of the dev containers and makes 2 to 10 releases a day. A repository that
pins one of them gets a Renovate pull request for almost each release: dreamscaper got three on
2026-12-31 (#383).

## What Changes

- `renovate/base.json` gets a rule for `ghcr.io/dan-petty/devtools/*`. The updates run on the schedule
  `* 0-3 * * 1` (Monday before 04:00 UTC), in the group `devtools stack images`, with one branch for a
  minor and a patch release.
- `tests/test-renovate-presets.sh` gets a case for the relation of the schedule and the group.
- `renovate/README.md` names the schedule.

No capability of `openspec/specs/` describes the Renovate presets, so the change has no spec delta.

The change fits one pull request.

## Impact

- `renovate/base.json`, `renovate/README.md` and `tests/test-renovate-presets.sh`.
- Each repository that extends the preset and pins a stack image. Today that is dreamscaper.
- The pin of `ghcr.io/dan-petty/devtools`, the image of the CI jobs, keeps its rules.

## Feasibility

- devtools made 53 releases from 2026-12-23 to 2026-12-31, with 2 to 10 on each day.
- A schedule of the full Monday is not sufficient. `.github/renovate.json` has one for
  `ghcr.io/dan-petty/devtools`, and it gave five pull requests on Monday 2026-12-28 (#352, #355, #359,
  #361 and #363). The Renovate CronJob runs every 2 hours, so the shorter schedule gives at most two.
- Renovate takes the schedule of a group branch from its first update. So the rule also sets the group.
- Renovate with `--platform=local --dry-run=lookup` and this preset puts `devtools/fullstack` of a
  `devcontainer.json` and `devtools/rust` of a `Dockerfile` on the branch
  `renovate/devtools-stack-images`. `ghcr.io/dan-petty/devtools` of a workflow, `valkey/valkey` and a
  Feature keep their branches.

## Existing Tool Considered

Renovate has the settings `schedule` and `groupName`. The change deletes no internal code.
