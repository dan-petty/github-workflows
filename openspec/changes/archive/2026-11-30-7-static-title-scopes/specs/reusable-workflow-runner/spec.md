## MODIFIED Requirements

### Requirement: A caller selects the runner of a reusable workflow
The reusable workflows `k8s-validate.yml`, `lint.yml` and `pr-title.yml` SHALL declare the `string` input `runs-on`, and SHALL run their job on the runner label that the input gives.

#### Scenario: A caller passes a runner label
- **WHEN** a caller workflow passes `runs-on` to `./.github/workflows/k8s-validate.yml`, to `./.github/workflows/lint.yml` and, with `scopes`, to `./.github/workflows/pr-title.yml`
- **THEN** `mise exec -- actionlint` on that caller reports no error

#### Scenario: A caller passes the name of its runner scale set
- **WHEN** a caller with the same owner as this repository passes the name of its runner scale set in `runs-on`
- **THEN** the live check of the jobs of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives that name in the labels of the job

## ADDED Requirements

### Requirement: The template title caller takes the runner of the variable RUNNER
The title caller that the repository template renders SHALL pass the repository variable `RUNNER` to the input `runs-on` of `pr-title.yml`.

#### Scenario: The rendered caller is valid
- **WHEN** `mise exec -- tests/test-repository-template.sh` runs actionlint on the title caller of each render
- **THEN** it reports no error

#### Scenario: A repository with no variable
- **WHEN** a repository with no variable `RUNNER` runs its rendered title caller
- **THEN** the live check of the jobs of the run gives the label `ubuntu-26.04` for the job `PR title / Semantic PR title`

#### Scenario: A repository with the variable
- **WHEN** the variable `RUNNER` of a repository of the same owner names its runner scale set
- **THEN** the live check of the jobs of the run gives that name in the labels of the job `PR title / Semantic PR title`
