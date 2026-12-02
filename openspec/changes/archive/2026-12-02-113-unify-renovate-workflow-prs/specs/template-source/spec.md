## MODIFIED Requirements

### Requirement: An update of an action or the image that a caller runs makes a release
Renovate SHALL give the commit prefix `fix(deps):` and a standard branch without `released-` to each update of an action or of the devtools image in `.github/workflows/**`, of a file of `templates/`, and of `.pre-commit-config.yaml`, so updates shared between `ci.yml` and reusable workflows or between `.pre-commit-config.yaml` and `templates/` stay in one pull request. Each other non-security update SHALL keep `chore(deps):`.

#### Scenario: The config is valid
- **WHEN** `renovate-config-validator --strict --no-global .github/renovate.json` runs on the repository
- **THEN** the command exits 0 and reports `.github/renovate.json` as valid

#### Scenario: One action in ci.yml and in a reusable workflow
- **WHEN** a newer release of `actions/checkout` exists in both `k8s-validate.yml` and `ci.yml`
- **THEN** Renovate evaluates one branch without `released-` with `fix(deps):` covering both `k8s-validate.yml` and `ci.yml`

#### Scenario: The image of the workflows
- **WHEN** a newer tag of the devtools image exists in both `lint.yml` and `ci.yml`
- **THEN** Renovate evaluates one branch without `released-` with `fix(deps):` covering both `lint.yml` and `ci.yml`

#### Scenario: A pin of the template
- **WHEN** a newer release of the hooks of `pre-commit-hooks` exists in both `templates/repository/.pre-commit-config.yaml` and `.pre-commit-config.yaml`
- **THEN** Renovate evaluates one branch without `released-` with `fix(deps):` covering both files

#### Scenario: The pull requests of Renovate
- **WHEN** Renovate opens an update of an action or image of a reusable workflow in this repository
- **THEN** the live check `GET /repos/dan-petty/github-workflows/pulls?state=all` gives a head branch without `released-` and a title that starts with `fix(deps):`
