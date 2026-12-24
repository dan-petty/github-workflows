## MODIFIED Requirements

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
