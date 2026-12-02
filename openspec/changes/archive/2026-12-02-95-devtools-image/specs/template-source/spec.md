## REMOVED Requirements

### Requirement: An update that a caller runs makes a release
**Reason**: The devtools image replaces the tools of `mise.toml`, `uv.lock` and `package-lock.json` that a reusable workflow installed. The requirement "An update of an action or the image that a caller runs makes a release" replaces it.
**Migration**: None.

## ADDED Requirements

### Requirement: An update of an action or the image that a caller runs makes a release
Renovate SHALL give the commit prefix `fix(deps):` and a branch name that starts with `renovate/released-` to each update of an action or of the devtools image in a workflow of `.github/workflows/` other than `ci.yml`, and of a file of `templates/`. Each other update, except a security update, SHALL keep `chore(deps):` and a branch without `released-`. No Renovate branch SHALL hold updates of both kinds.

#### Scenario: The config is valid
- **WHEN** the job `workflows` of `ci.yml` runs the step `Validate the Renovate config` on the repository
- **THEN** the step succeeds

#### Scenario: One action in ci.yml and in a reusable workflow
- **WHEN** a newer release of `actions/checkout` exists and Renovate runs with `--platform=local`
- **THEN** the update of `k8s-validate.yml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `ci.yml` is on a branch without `released-` with `chore(deps):`

#### Scenario: The image of the workflows
- **WHEN** a newer tag of the devtools image exists and Renovate runs with `--platform=local`
- **THEN** the update of the line `image:` of `lint.yml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `ci.yml` is on a branch without `released-` with `chore(deps):`

#### Scenario: A pin of the template
- **WHEN** a newer release of the hooks of `pre-commit-hooks` exists and Renovate runs with `--platform=local`
- **THEN** the update of `templates/repository/.pre-commit-config.yaml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `.pre-commit-config.yaml` is on a branch without `released-` with `chore(deps):`

#### Scenario: The pull requests of Renovate
- **WHEN** Renovate opens the update of an action of a reusable workflow in this repository
- **THEN** the live check `GET /repos/dan-petty/github-workflows/pulls?state=all` gives a head branch `renovate/released-*` and a title that starts with `fix(deps):`
