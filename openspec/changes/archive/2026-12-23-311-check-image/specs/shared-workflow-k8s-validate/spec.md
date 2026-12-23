## ADDED Requirements

### Requirement: The job Repository checks runs in the image that the caller gives
`k8s-validate.yml` SHALL declare the `string` input `check-image`, empty by default. When it is not empty, the job `Repository checks` SHALL run in a container with that image as root, and the input `container` SHALL NOT apply to the job. When the value holds no `@sha256:`, the job SHALL NOT start that image, and its first step SHALL fail the job for each value that does not end with a SHA-256 digest. The job `Validate` SHALL NOT read the input.

#### Scenario: An image whose user is not root
- **WHEN** `ci.yml` calls the workflow with `check-image` set to an image of the user 1000 and with the line `check-image 1`, whose target runs a command that only that image holds and tests that the user is root
- **THEN** the live check of the check runs of the head commit gives `K8s check image / Repository checks` with the conclusion `success`

#### Scenario: An image with no digest
- **WHEN** `tests/test-container-input.sh` evaluates the image of the job and runs its first step with `example.com/tools:1.0`
- **THEN** the image is the devtools image, or empty with `container: false`, and the step exits 1

## MODIFIED Requirements

### Requirement: Each job runs in the devtools image
The jobs `Validate` and `Repository checks` SHALL run in a container with the devtools image when the input `container` is true, which is the default, and SHALL run on the runner with no container when it is false. The job `Repository checks` SHALL do so only when `check-image` is empty. The jobs SHALL name the devtools image as a tag with its digest in the string of the image, and SHALL call the tools from `PATH`. The jobs SHALL install no package and run no mise.

#### Scenario: The jobs of the fixtures
- **WHEN** `ci.yml` runs the jobs `k8s-validate` and `k8s-repository-checks` on this repository
- **THEN** the live check of the check runs of the head commit gives `K8s run / Validate` and `K8s repository checks / Repository checks` with the conclusion `success`

#### Scenario: The repository checks with no container
- **WHEN** `ci.yml` calls the workflow with `container: false` and with the line `check-host 1`, whose target tests that the user is not root
- **THEN** the live check of the check runs of the head commit gives `K8s check host / Repository checks` with the conclusion `success`

#### Scenario: Renovate reads each devtools image
- **WHEN** `tests/test-container-input.sh` runs the regex manager of `.github/renovate.json` on each line of `k8s-validate.yml` that names the devtools image
- **THEN** each line gives the image, its tag and its digest
