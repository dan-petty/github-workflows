# shared-workflow-opentofu Specification

## Purpose

The reusable workflow `opentofu.yml` gives each repository one job that checks its OpenTofu code with the format, tflint, trivy and `tofu validate`, with the tool versions of the repository that calls it.

## Requirements

### Requirement: One job checks the OpenTofu code of the caller
The reusable workflow `opentofu.yml` SHALL run one job with the name `OpenTofu` on the repository of the caller. The job SHALL run `tofu fmt -check -recursive` of the input `directory`, `tflint --init` and `tflint --recursive` in that folder with the input `tflint-config`, `trivy config --severity HIGH,CRITICAL` of each example, and `tofu init -backend=false` and `tofu validate` of each example. The job SHALL fail when a step fails, and SHALL need no cloud credential of its own.

#### Scenario: A module with no finding
- **WHEN** `ci.yml` runs the job `opentofu`, which calls `$/.github/workflows/opentofu.yml` for `tests/fixtures/opentofu/`
- **THEN** the live check of the check runs of the head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives `OpenTofu run / OpenTofu` with the conclusion `success`

#### Scenario: Each step finds its defect
- **WHEN** `tests/test-opentofu-check.sh` runs `scripts/opentofu-check.sh` on copies of the fixture with a file that `tofu fmt` would change, a variable with no description, a security group that is open to the internet, and an example with a missing argument
- **THEN** the step `fmt`, `tflint`, `trivy` and `validate` each exits with a failure, and names the file, the rule, the finding or the argument

#### Scenario: A step of the job
- **WHEN** `scripts/opentofu-check.sh fmt tflint trivy validate` runs with `DIRECTORY=tf`, `EXAMPLES='tf/examples/*'`, `TFLINT_CONFIG=.tflint.hcl` and `TRIVY_IGNORE_FILE=tf/.trivyignore.yaml` in a checkout of dan-petty/infra
- **THEN** it exits 0 and runs `tofu validate` once for each of the folders of `tf/examples/`

### Requirement: The caller names its examples
The input `examples` SHALL take one path or pattern on each line, relative to the repository root. Empty, it SHALL select each folder of `<directory>/examples/`, and a directory with no such folder SHALL have no example. A pattern that matches no folder SHALL fail the steps `trivy` and `validate`.

#### Scenario: A pattern with no folder
- **WHEN** `tests/test-opentofu-check.sh` runs the step `validate` with `EXAMPLES='tf/none/*'`
- **THEN** the step exits with a failure

#### Scenario: A directory with no examples
- **WHEN** `tests/test-opentofu-check.sh` runs the steps `trivy` and `validate` with a `DIRECTORY` that has no folder `examples`
- **THEN** both steps exit 0

#### Scenario: A folder name with a space
- **WHEN** `tests/test-opentofu-check.sh` runs the steps `trivy` and `validate` with `DIRECTORY="my tf"`, once with an empty `EXAMPLES` and once with `EXAMPLES='my tf/examples/*'`
- **THEN** each run exits 0 and runs `tofu validate` once for the one example

### Requirement: The caller gives the trivy ignore file and the values of an example
The input `trivy-ignorefile` SHALL be passed to `trivy config` with `--ignorefile`, and a file that does not exist SHALL fail the step. The step SHALL pass the file `<example>/<name>.tfvars.example` to `trivy config` with `--tf-vars` when the file exists.

#### Scenario: An ignore file that names the findings
- **WHEN** `tests/test-opentofu-check.sh` runs the step `trivy` on an example with two findings, once with no ignore file and once with an ignore file that names both
- **THEN** the first run exits with a failure and names the finding, and the second run exits 0

#### Scenario: An ignore file that does not exist
- **WHEN** `tests/test-opentofu-check.sh` runs the step `trivy` with `TRIVY_IGNORE_FILE` of a missing file
- **THEN** the step exits with a failure

### Requirement: The caller can run its own test script
The input `test-script` SHALL name an executable script of the caller. The job SHALL run it after the checks of the examples, with OpenTofu, tflint and trivy on `PATH`, and SHALL fail when the script fails or is not an executable file. Empty, the job SHALL run no script.

#### Scenario: A script that fails
- **WHEN** `tests/test-opentofu-check.sh` runs the step `test` with a script that exits 3
- **THEN** the step exits with a failure and its output holds the output of the script

#### Scenario: No script
- **WHEN** `tests/test-opentofu-check.sh` runs the step `test` with an empty `TEST_SCRIPT`
- **THEN** the step exits 0

### Requirement: The job asks for the read of the contents only
The job `OpenTofu` SHALL ask for the permission `contents: read` and for no other permission, SHALL set `timeout-minutes`, SHALL set `DO_NOT_TRACK`, and SHALL pin each action to a commit. A caller SHALL grant `contents: read` on the calling job.

#### Scenario: The linters
- **WHEN** `actionlint` and `zizmor --offline .github/` run in this repository
- **THEN** both exit 0

#### Scenario: A caller with no grant
- **WHEN** a workflow with `permissions: {}` calls `opentofu.yml` from a job with no permission
- **THEN** the live check of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>`, gives the conclusion `startup_failure`

### Requirement: A caller selects the runner of the job
`opentofu.yml` SHALL declare the `string` input `runs-on` and SHALL run its job on the runner label that the input gives. Empty, the job SHALL run on the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: A caller passes no runner input
- **WHEN** `ci.yml` calls `opentofu.yml` with no `runs-on` input
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the label `ubuntu-26.04` for the job `OpenTofu run / OpenTofu`

### Requirement: The job runs in the devtools image
`opentofu.yml` SHALL declare the `boolean` input `container`, `true` by default. The job `OpenTofu` SHALL run in a container with the devtools image when the input is true, and SHALL run on the runner with no container when it is false. It SHALL name the image as a tag with its digest in the string of `container:`, and SHALL call OpenTofu, tflint and trivy from `PATH`. The job SHALL install no package and run no mise.

#### Scenario: The fixture
- **WHEN** `ci.yml` runs the job `opentofu` on the fixture `tests/fixtures/opentofu/` with no input `container`
- **THEN** the live check of the check runs of the head commit gives `OpenTofu run / OpenTofu` with the conclusion `success`, and its job has the step `Initialize containers`

#### Scenario: A runner with no Docker
- **WHEN** a caller passes `container: false` and, in `runs-on`, the name of its runner scale set, whose pods run the devtools image with no Docker
- **THEN** the live check of the job, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives the conclusion `success` and shows no step `Initialize containers`
