## ADDED Requirements

### Requirement: An update that a caller runs makes a release
Renovate SHALL give the commit prefix `fix(deps):` and a branch name that starts with `renovate/released-` to each update of an action or a version in a workflow of `.github/workflows/` other than `ci.yml`, of a tool of `mise.toml` that a reusable workflow installs, and of a file of `templates/`. Each other update, except a security update, SHALL keep the prefix `chore(deps):` and a branch name without `released-`. No Renovate branch SHALL hold updates of both kinds.

#### Scenario: The config is valid
- **WHEN** `npx --yes --package renovate@45.6.0 -- renovate-config-validator --strict .github/renovate.json` runs in the repository
- **THEN** it exits 0

#### Scenario: One action in ci.yml and in a reusable workflow
- **WHEN** a newer release of `actions/checkout` exists and Renovate runs with `--platform=local`
- **THEN** the update of `k8s-validate.yml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `ci.yml` is on a branch without `released-` with `chore(deps):`

#### Scenario: The tools of mise.toml
- **WHEN** newer releases of yq and of Node exist and Renovate runs with `--platform=local`
- **THEN** the update of yq is on a branch `renovate/released-*` with `fix(deps):`, and the update of Node is on a branch without `released-` with `chore(deps):`

#### Scenario: A pin of the template
- **WHEN** a newer release of the hooks of `pre-commit-hooks` exists and Renovate runs with `--platform=local`
- **THEN** the update of `templates/repository/.pre-commit-config.yaml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `.pre-commit-config.yaml` is on a branch without `released-` with `chore(deps):`

#### Scenario: The pull requests of Renovate
- **WHEN** Renovate opens the update of an action of a reusable workflow in this repository
- **THEN** the live check `GET /repos/dan-petty/github-workflows/pulls?state=all` gives a head branch `renovate/released-*` and a title that starts with `fix(deps):`
