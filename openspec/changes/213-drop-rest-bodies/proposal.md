# Proposal: #213

## Why

Issue #213: `templates/repository/github/repository.yaml.jinja` holds the raw REST body of each repository setting, and `templates/github-repository.schema.json` is a hand-written schema of 391 lines. The OpenTofu module of dan-petty/infra (#240, closed) now owns the settings `repository`, `vulnerability_alerts`, `actions_workflow_permissions` and `environments` through provider resources, and its variable types validate the input. The duplicate bodies and the schema drift from the GitHub API and need manual upkeep.

## What Changes

- `templates/repository/github/repository.yaml.jinja` drops the keys `repository`, `vulnerability_alerts`, `actions_workflow_permissions` and `environments`. It keeps `private_vulnerability_reporting`, `immutable_releases`, `code_scanning_default_setup` and the `rulesets` key with the ruleset `main`, which holds the `required_status_checks`, `code_scanning`, `code_quality` and, with the answer `code_coverage`, `code_coverage` rules. The header drops the schema reference.
- `templates/github-repository.schema.json` is deleted.
- `github/repository.yaml` of this repository drops the same four keys and the schema reference in its header.
- `templates/README.md` drops the schema text and the four rows of the settings table.
- `tests/test-repository-template.sh` asserts the reduced keys, the absent schema, the absent references, and that `copier update` writes no dropped key. The case `simple: the environment release` asserts that the render holds no `environments` key.
- The change is breaking for a consumer that reads the dropped keys. The onboard rows of devops-cli read them with `.get(...) or {}`, so a missing key renders safely. The commit type of the pull request is `refactor`, as the issue title gives it.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `template-file-owners`: adds the requirements of the reduced settings baseline.

## Impact

`templates/repository/github/repository.yaml.jinja`, `templates/github-repository.schema.json`, `github/repository.yaml`, `templates/README.md` and `tests/test-repository-template.sh`. A repository that a Copier update moves to the next release loses the four keys in its `github/repository.yaml`.

## Feasibility

- The premise holds at `origin/main`: `git grep -n -E '^(repository|vulnerability_alerts|actions_workflow_permissions|environments):' templates/repository/github/repository.yaml.jinja github/repository.yaml` prints the four keys, and `wc -l templates/github-repository.schema.json` prints 391.
- The schema is named in `templates/README.md`, in the header of the template and in `github/repository.yaml` only: `git grep -l github-repository.schema.json` lists those three files and the test script no other file.
- The tests of the scenarios fail on the base commit and pass with the change (`bash tests/test-repository-template.sh`).
- No open pull request covers #213: `devops gh pr list --state open` lists no pull request on these files.

## Existing Tool Considered

The `integrations/github` OpenTofu provider covers the dropped settings through the resources `github_repository`, `github_repository_vulnerability_alerts`, `github_actions_repository_permissions` and `github_repository_environment`. It has no resource for `private_vulnerability_reporting`, `immutable_releases`, `code_scanning_default_setup` and the `code_quality` rule, so the template keeps those. The change builds no code. It deletes 391 lines of the schema and the four REST bodies of the template, and the four copies in `github/repository.yaml`.
