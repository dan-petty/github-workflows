## MODIFIED Requirements

### Requirement: A caller selects the runner of a reusable workflow
The reusable workflows `ansible.yml`, `k8s-validate.yml`, `lint.yml`, `pr-title.yml` and `private-data.yml` SHALL declare the `string` input `runs-on`, and SHALL run their job on the runner label that the input gives.

#### Scenario: A caller passes a runner label
- **WHEN** a caller workflow passes `runs-on` to `$/.github/workflows/ansible.yml`, to `$/.github/workflows/k8s-validate.yml`, to `$/.github/workflows/lint.yml`, to `$/.github/workflows/private-data.yml` and, with `scopes`, to `$/.github/workflows/pr-title.yml`
- **THEN** `actionlint` on that caller reports no error

#### Scenario: A caller passes the name of its runner scale set
- **WHEN** a caller with the same owner as this repository passes the name of its runner scale set in `runs-on`
- **THEN** the live check of the jobs of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives that name in the labels of the job
