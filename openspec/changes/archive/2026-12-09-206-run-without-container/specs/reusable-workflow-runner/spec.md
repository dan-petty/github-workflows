## ADDED Requirements

### Requirement: A caller runs the job of a reusable workflow without a container

The reusable workflows `ansible.yml` and `k8s-validate.yml` SHALL declare the `boolean` input `container` with the default `true`. They SHALL run each job in the devtools image as a container when the input is true, and SHALL run each job on the runner with no container when the input is false. The `container:` of each job SHALL hold the image with its tag and digest as one string, which a Renovate custom manager of type `regex` reads, and the rule `fix(deps):` SHALL cover that manager.

#### Scenario: The test of the input

- **WHEN** `tests/test-container-input.sh` runs
- **THEN** it exits with code 0 and prints `all checks passed`

#### Scenario: A caller passes container false on its own runner

- **WHEN** a caller passes `container: false` and the name of its runner scale set in `runs-on`
- **THEN** the live check of the steps of the job, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, shows no step `Initialize containers`
