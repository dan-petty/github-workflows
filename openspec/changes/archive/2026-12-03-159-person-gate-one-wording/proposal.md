# Proposal

## Why

Issue #159: pull request 141 gave the project steps of the instructions to agents. A review of that pull request found that the list of the reasons for `Pending a person:` is exclusive, that the files say 2 retries where SECURITY.md of devops-cli says 1, that `AGENTS.md` does not list the steps that a person keeps, and that the message of a missing release credential tells an agent to start the release job again. Copier renders the template files into each repository that takes the template, so one edit here reaches all of them.

## What Changes

- `templates/repository/openspec/config.yaml` and its copy `openspec/config.yaml`: the `Pending a person:` bullet names the 7 steps that a person keeps. The retry limit is 1. The second agent works in a separate session. The prefix stays, because devops-cli writes and reads it.
- `templates/README.md`, `.github/labels.yml` and `github/repository.yaml`: the review steps name "a second agent in a separate session" and a limit of 1 retry.
- `AGENTS.md`: rule 11 lists the 7 steps that a person keeps and the rule of an agent step.
- `.github/workflows/release.yml`: the message of a missing release credential has an agent run `devops repos onboard <repo> --confirm --only 5,6`, and a person starts the release.
- `.github/workflows/pr-title-caller.yml`: the comment names the command of the check, `devops repos onboard dan-petty/github-workflows --plan --only 8`, and the retry action.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None. The change alters no behavior that a consumer observes. It sets skip_specs: true, because it edits comments, one error message and the text of instructions.

## Impact

- Rendered in each repository that takes the template: `openspec/config.yaml`.
- Called by each repository with the release flow: the error message of `.github/workflows/release.yml`.
- This repository only: `AGENTS.md`, `openspec/config.yaml`, `.github/labels.yml`, `github/repository.yaml`, `.github/workflows/pr-title-caller.yml`, `templates/README.md`.

## Feasibility

- `git grep -n -i -E 'failed retries|at most 2 times|Pending a person'` in the live tree finds the 2-retry text in 7 files and the exclusive list in the 2 OpenSpec configs.
- `devops repos onboard --help` lists `--only <str>`, `--plan` and `--confirm`. The `--plan` form reads and compares only.
- The workflow release.yml does not limit a new run of the job to the release pull request: a new run of the job after the merge of that pull request creates the tag and the GitHub release. So a release stays with a person.
- `git grep` finds no test that reads these texts.

## Existing Tool Considered

No tool applies: the change is the text of instructions, comments and one message. The change deletes no internal code.
