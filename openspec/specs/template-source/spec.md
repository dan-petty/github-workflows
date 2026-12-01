# template-source Specification

## Purpose

This repository is the source of the repository template and of the reusable workflows, not a render of the template: it pins no release of itself, and its root release tags are the versions that Copier and Renovate read.

## Requirements

### Requirement: The template source is not a render of the template
The repository SHALL hold no `.copier-answers.yml`. Its callers `.github/workflows/pr-title-caller.yml` and `.github/workflows/release-caller.yml` SHALL call the reusable workflows of the same commit with `uses: ./.github/workflows/<workflow>.yml`, and no workflow of the repository SHALL pin a release of the repository.

#### Scenario: No answers file and no pin of the repository
- **WHEN** `git ls-files .copier-answers.yml` and `grep -rnE '^[^#]*uses: dan-petty/github-workflows/' .github/workflows/` run in the repository
- **THEN** both print nothing, and `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/workflows/` exit 0

#### Scenario: The title check keeps its name
- **WHEN** a pull request into `main` opens
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives the check `PR title / Semantic PR title`

### Requirement: The releases are root tags
release-please SHALL release the root package with tags `vX.Y.Z` and no component, so that Copier and the copier manager of Renovate read each tag as a PEP 440 version. The first release SHALL be `v0.1.0`.

#### Scenario: The release-please config is valid
- **WHEN** `check-jsonschema` checks `release-please-config.json` and `.release-please-manifest.json` with the schemas of release-please
- **THEN** both pass

#### Scenario: The first release
- **WHEN** the first release pull request of `release-caller.yml` merges
- **THEN** the live check `GET /repos/dan-petty/github-workflows/releases/latest` gives the tag `v0.1.0`

### Requirement: An update that a caller runs makes a release
Renovate SHALL give the commit prefix `fix(deps):` and a branch name that starts with `renovate/released-` to each update of an action or a version in a workflow of `.github/workflows/` other than `ci.yml`, of a tool that a reusable workflow installs from `mise.toml`, `uv.lock` or `package-lock.json`, and of a file of `templates/`. Each other update, except a security update, SHALL keep `chore(deps):` and a branch without `released-`. No Renovate branch SHALL hold updates of both kinds.

#### Scenario: The config is valid
- **WHEN** `mise exec -- node_modules/.bin/renovate-config-validator --strict` runs in the repository
- **THEN** it exits 0

#### Scenario: One action in ci.yml and in a reusable workflow
- **WHEN** a newer release of `actions/checkout` exists and Renovate runs with `--platform=local`
- **THEN** the update of `k8s-validate.yml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `ci.yml` is on a branch without `released-` with `chore(deps):`

#### Scenario: The tools of mise.toml
- **WHEN** newer releases of yq and of jq exist and Renovate runs with `--platform=local`
- **THEN** the update of yq is on a branch `renovate/released-*` with `fix(deps):`, and the update of jq is on a branch without `released-` with `chore(deps):`

#### Scenario: The packages that lint.yml installs
- **WHEN** newer releases of yamllint, of Renovate and of release-please exist and Renovate runs with `--platform=local`
- **THEN** the updates of yamllint and Renovate are on branches `renovate/released-*` with `fix(deps):`, and the update of release-please is on a branch without `released-` with `chore(deps):`

#### Scenario: A pin of the template
- **WHEN** a newer release of the hooks of `pre-commit-hooks` exists and Renovate runs with `--platform=local`
- **THEN** the update of `templates/repository/.pre-commit-config.yaml` is on a branch `renovate/released-*` with `fix(deps):`, and the update of `.pre-commit-config.yaml` is on a branch without `released-` with `chore(deps):`

#### Scenario: The pull requests of Renovate
- **WHEN** Renovate opens the update of an action of a reusable workflow in this repository
- **THEN** the live check `GET /repos/dan-petty/github-workflows/pulls?state=all` gives a head branch `renovate/released-*` and a title that starts with `fix(deps):`
