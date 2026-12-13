# template-source Specification

## Purpose

This repository is the source of the repository template and of the reusable workflows, not a render of the template: it pins no release of itself, and its root release tags are the versions that Copier and Renovate read.

## Requirements

### Requirement: The template source is not a render of the template
The repository SHALL hold no `.copier-answers.yml`. Its callers `.github/workflows/pr-title-caller.yml` and `.github/workflows/release-caller.yml` SHALL call the reusable workflows of the same commit with `uses: $/.github/workflows/<workflow>.yml`, and no workflow of the repository SHALL pin a release of the repository.

#### Scenario: No answers file and no pin of the repository
- **WHEN** `git ls-files .copier-answers.yml` and `grep -rnE '^[^#]*uses: dan-petty/github-workflows/' .github/workflows/` run in the repository
- **THEN** both print nothing, and `actionlint` and `zizmor --offline .github/workflows/` exit 0

#### Scenario: The title check keeps its name
- **WHEN** a pull request into `main` opens
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives the check `PR title / Semantic PR title`

### Requirement: The releases are root tags
release-please SHALL release the root package with tags `vX.Y.Z` and no component, so that Copier and the copier manager of Renovate read each tag as a PEP 440 version. The first release SHALL be `v0.1.0`.

#### Scenario: The first release
- **WHEN** the first release pull request of `release-caller.yml` merges
- **THEN** the live check `GET /repos/dan-petty/github-workflows/releases/latest` gives the tag `v0.1.0`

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

### Requirement: The zizmor settings hold no self-repository ignore
`.github/zizmor.yml` SHALL hold no rule `self-repository` and no ignore entry for it. Each call of a workflow of this repository SHALL use the form `$/.github/workflows/<workflow>.yml`, and the rendered release caller SHALL hold no comment `zizmor: ignore[self-repository]`.

#### Scenario: The settings hold no ignore
- **WHEN** `yq -e '(.rules // {}) | has("self-repository") | not' .github/zizmor.yml` runs in the devtools image
- **THEN** the command exits 0 and prints `true`

#### Scenario: The checks accept the form
- **WHEN** `actionlint` and `zizmor --offline .github/` run in the devtools image
- **THEN** both commands exit 0, and zizmor reports no finding of the rule `self-repository`
