## MODIFIED Requirements

### Requirement: The job Repository checks runs in the image that the caller gives
`k8s-validate.yml` SHALL declare the `string` input `check-image`, empty by default. When it is not empty, the job `Repository checks` SHALL run in a container with that image as root, and the input `container` SHALL NOT apply to the job. When the value holds no `@sha256:`, the job SHALL NOT start that image, and its first step SHALL fail the job for each value that does not end with a SHA-256 digest. The job `Validate` SHALL NOT read the input.

#### Scenario: An image whose user is not root
- **WHEN** `ci.yml` calls the workflow with `check-image` set to a public image of another project with the user 1000 and with the line `check-image 1`, whose target finds a user that only that image has and tests that it runs as root
- **THEN** the live check of the check runs of the head commit gives `K8s check image / Repository checks` with the conclusion `success`

#### Scenario: An image with no digest
- **WHEN** `tests/test-container-input.sh` evaluates the image of the job and runs its first step with `example.com/tools:1.0`
- **THEN** the image is the devtools image, or empty with `container: false`, and the step exits 1
