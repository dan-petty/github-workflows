## MODIFIED Requirements

### Requirement: Inputs add the build and the test of the caller
`ansible.yml` SHALL declare the `string` inputs `working-directory`, `check-targets`, `lint-directory`, `collection-directory` and `test-script`. With `collection-directory`, the job SHALL build the collection and fail when no archive results. With `test-script`, the job SHALL run that script of the caller after the checks and fail when it fails. Each command SHALL run in `working-directory`.

#### Scenario: A collection and a script
- **WHEN** the commands of the job run on `tests/fixtures/ansible` with `lint-directory` and `collection-directory` set to `collection` and `test-script` set to `test.sh`
- **THEN** each command exits 0, and `test.sh` prints `Hello, world` from the installed archive

#### Scenario: Make targets
- **WHEN** the commands of the job run on `tests/fixtures/ansible` with `check-targets` `syntax lint`
- **THEN** each command exits 0

#### Scenario: A failed test script
- **WHEN** the commands of the job run with a `test-script` that exits 1
- **THEN** the job commands exit non-zero

## REMOVED Requirements

### Requirement: The tools come from the lock files of the caller
**Reason**: The job runs in the devtools image, so ansible-core and ansible-lint have the versions of the image tag of the workflow, and the input `setup-target` ends.
**Migration**: A caller removes the input `setup-target`, and the `uv.lock` pins of ansible-core and ansible-lint that served this workflow.

### Requirement: The caller owns every tool version
**Reason**: The image tag of the workflow owns each tool version.
**Migration**: None.

## ADDED Requirements

### Requirement: The job runs in the devtools image
The job `Ansible` SHALL run in a container with the devtools image, named as a tag with its digest in `container: image:`, and SHALL call ansible-lint, ansible-galaxy and make from `PATH`. The job SHALL install no package and run no mise or uv.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the jobs `ansible` and `ansible-targets` of `ci.yml`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`
