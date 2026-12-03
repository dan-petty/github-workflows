# Proposal

## Why

Issue #140: the owner decided on 2026-12-03 that an agent does each project management step that a command can do. Examples are a cleanup after a migration, a credential rotation that shows no value, a repository setting and a homelab node action. Each instruction names the actor, the command, a measurable limit, a review by a second agent and the stop rule. The template and the instructions of this repository still give such steps to a person. Copier renders the template files into each repository that takes the template, so one edit here reaches all of them.

## What Changes

- `templates/repository/openspec/config.yaml` and its copy `openspec/config.yaml`: an agent runs each check that a command can do, with at most 2 retries. A second agent reviews the result. A `Pending a person:` bullet names 1 of the 4 reasons that design.md lists. The prefix stays, because devops-cli writes and reads it.
- `templates/repository/openspec/config.yaml` and `templates/README.md`: an agent writes the first line of the context from README.md, in at most 300 characters, and a second agent reviews it.
- `templates/README.md`, `.github/labels.yml` and `github/repository.yaml`: an agent keeps the copies of the template files by pull request. A second agent reviews each copy.
- `.github/workflows/pr-title-caller.yml`: the agent that adds a scope label adds the scope to the title check in the same pull request.
- `.github/workflows/release.yml`: the error of a missing release credential names `devops repos onboard <repo> --confirm --only 5,6`. The command seals the stored key and prints none of it. A key that is not stored stays with a person.
- `copier.yml`, `templates/repository/.github/labels.yml.jinja` and `templates/README.md`: the example label reads "A change that waits for a review".
- `openspec/specs/ci-check-names/spec.md`: the scenario of the ruleset names the root `tf/github/dan-petty` of dan-petty/infra, which holds the ruleset, and no person.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ci-check-names`: the scenario of the ruleset names the OpenTofu root that applies it.

## Impact

- Rendered in each repository that takes the template: `openspec/config.yaml`, `.github/labels.yml` (the message of a refused answer only) and the help of the question `extra_labels`.
- Called by each repository with the release flow: the error message of `.github/workflows/release.yml`.
- This repository only: `openspec/config.yaml`, `.github/labels.yml`, `github/repository.yaml`, `.github/workflows/pr-title-caller.yml`, `templates/README.md`, `openspec/specs/ci-check-names/spec.md`.

## Feasibility

- `devops repos onboard --help` of devops-cli lists `--only <str>`, `--confirm` and `--rotate-release-key`. Its document `docs/repos/onboard.md` says that row 6 seals `RELEASE_APP_PRIVATE_KEY` and that "No output, log, plan or error holds the value". Row 5 writes the variable `RELEASE_APP_CLIENT_ID`, and row 8 creates each label of `.github/labels.yml` that GitHub lacks.
- `devops gh api repos/dan-petty/infra/contents/tf/github/dan-petty/repositories.yaml` lists `github-workflows` with `ruleset_id: 28268030`. The module default of `required_checks` is `["CI gate", "PR title / Semantic PR title"]`. `GET /repos/dan-petty/github-workflows/rulesets/28268030` lists the same 2 contexts.
- `git grep -n 'Pending a person'` in devops-cli finds the prefix in `src/devops_cli/lang/en/messages.py` and in ADR 0010, so the prefix stays.
- `git grep -n -i -E 'person must review|a person writes|a person keeps|repository admin adds'` finds no test that reads these texts.

## Existing Tool Considered

No tool applies: the change is the text of instructions, comments and messages. The change deletes no internal code.
