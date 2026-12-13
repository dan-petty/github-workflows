## MODIFIED Requirements

### Requirement: A caller selects the runner of a reusable workflow
The reusable workflows `ansible.yml`, `image.yml`, `k8s-validate.yml`, `lint.yml`, `pr-title.yml` and `private-data.yml` SHALL declare the `string` input `runs-on`, and SHALL run their job on the runner label that the input gives.

#### Scenario: A caller passes a runner label
- **WHEN** a caller workflow passes `runs-on` to `./.github/workflows/ansible.yml`, to `./.github/workflows/image.yml` (with `targets`), to `./.github/workflows/k8s-validate.yml`, to `./.github/workflows/lint.yml`, to `./.github/workflows/private-data.yml` and, with `scopes`, to `./.github/workflows/pr-title.yml`
- **THEN** `actionlint` on that caller reports no error

#### Scenario: A caller passes the name of its runner scale set
- **WHEN** a caller with the same owner as this repository passes the name of its runner scale set in `runs-on`
- **THEN** the live check of the jobs of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives that name in the labels of the job

### Requirement: An empty runner input keeps the GitHub-hosted runner
When a caller passes no `runs-on` input, or an empty value, the job SHALL run on the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: A caller passes no runner input
- **WHEN** `ci.yml` calls `ansible.yml`, `k8s-validate.yml`, `lint.yml` and `private-data.yml`, `image-caller.yml` calls `image.yml`, and `pr-title-caller.yml` calls `pr-title.yml`, with no `runs-on` input
- **THEN** the live check of the jobs of the run gives the label `ubuntu-26.04` for the jobs `Ansible / Ansible`, `K8s run / Validate`, `Workflows / Lint`, `Private-data guard / Scan`, `Image / Image` and `PR title / Semantic PR title`
