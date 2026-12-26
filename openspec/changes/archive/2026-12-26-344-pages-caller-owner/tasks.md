# Tasks

## 1. The rule and its test

Kind: behavior. Changes: `tests/test-renovate-presets.sh`, `renovate/base.json`.

- [x] 1.1 Read the list of the callers from `templates/repository/`, and compare it with the rule. The case fails for `pages.yml`
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.2 Name `pages.yml` in the rule and in its description
  - Verification: `$ tests/test-renovate-presets.sh`

## 2. The documents

Kind: documents. Changes: `README.md`, `renovate/README.md`, `templates/README.md`.

- [x] 2.1 Name each rendered caller, and describe the exception of a repository with its own file
  - Verification: `$ test "$(grep -lF '.github/workflows/pages.yml' README.md renovate/README.md templates/README.md | wc -l)" = 3`

## Workflow follow-up

- #345: dotfiles, dreamscaper and infra take the answer `pages_workflow: true`, and devops-cli sets the exception, in the pull request of the next copier update of each repository.
