# reusable-workflow-runner Specification

## Purpose

The runner of the job of each reusable workflow of this repository that a caller can move to its own runner, and the GitHub-hosted runner that a caller gets when it selects none.

## Requirements

### Requirement: A caller selects the runner of a reusable workflow
The reusable workflows `ansible.yml`, `image.yml`, `k8s-validate.yml`, `lint.yml`, `pr-title.yml` and `private-data.yml` SHALL declare the `string` input `runs-on`, and SHALL run their job on the runner label that the input gives.

#### Scenario: A caller passes a runner label
- **WHEN** a caller workflow passes `runs-on` to `$/.github/workflows/ansible.yml`, to `$/.github/workflows/image.yml` (with `targets`), to `$/.github/workflows/k8s-validate.yml`, to `$/.github/workflows/lint.yml`, to `$/.github/workflows/private-data.yml` and, with `scopes`, to `$/.github/workflows/pr-title.yml`
- **THEN** `actionlint` on that caller reports no error

#### Scenario: A caller passes the name of its runner scale set
- **WHEN** a caller with the same owner as this repository passes the name of its runner scale set in `runs-on`
- **THEN** the live check of the jobs of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives that name in the labels of the job

### Requirement: An empty runner input keeps the GitHub-hosted runner
When a caller passes no `runs-on` input, or an empty value, the job SHALL run on the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: A caller passes no runner input
- **WHEN** `ci.yml` calls `ansible.yml`, `k8s-validate.yml`, `lint.yml` and `private-data.yml`, `image-caller.yml` calls `image.yml`, and `pr-title-caller.yml` calls `pr-title.yml`, with no `runs-on` input
- **THEN** the live check of the jobs of the run gives the label `ubuntu-26.04` for the jobs `Ansible / Ansible`, `K8s run / Validate`, `Workflows / Lint`, `Private-data guard / Scan`, `Image / Image` and `PR title / Semantic PR title`

### Requirement: The template title caller takes the runner of the variable RUNNER
The title caller that the repository template renders SHALL pass the repository variable `RUNNER` to the input `runs-on` of `pr-title.yml`.

#### Scenario: The rendered caller is valid
- **WHEN** `tests/test-repository-template.sh` runs actionlint on the title caller of each render
- **THEN** it reports no error

#### Scenario: A repository with no variable
- **WHEN** a repository with no variable `RUNNER` runs its rendered title caller
- **THEN** the live check of the jobs of the run gives the label `ubuntu-26.04` for the job `PR title / Semantic PR title`

#### Scenario: A repository with the variable
- **WHEN** the variable `RUNNER` of a repository of the same owner names its runner scale set
- **THEN** the live check of the jobs of the run gives that name in the labels of the job `PR title / Semantic PR title`

### Requirement: A caller runs the job of a reusable workflow without a container

The reusable workflows `ansible.yml`, `k8s-validate.yml`, `opentofu.yml`, `pr-title.yml`, `pre-commit.yml` and `private-data.yml` SHALL declare `container` (`boolean`, default `true`), running in the pinned devtools container when true or directly on the runner when false. Renovate's `custom.regex` manager under `fix(deps):` SHALL parse each `container:` expression, and the three template callers SHALL pass `container: ${{ vars.RUNNER == '' }}`.

#### Scenario: The test of the input

- **WHEN** `tests/test-container-input.sh` runs
- **THEN** it exits with code 0 and prints `all checks passed`

#### Scenario: A caller passes container false on its own runner

- **WHEN** a caller passes `container: false` and the name of its runner scale set in `runs-on`
- **THEN** the live check of the steps of the job, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, shows no step `Initialize containers`

#### Scenario: Template callers pass the container expression

- **WHEN** `tests/test-repository-template.sh` renders the template with defaults
- **THEN** `.github/workflows/pr-title.yml`, `.github/workflows/pre-commit.yml` and `.github/workflows/private-data.yml` each pass `container: ${{ vars.RUNNER == '' }}`
