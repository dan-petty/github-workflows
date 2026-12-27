# shared-workflow-ansible Specification

## Purpose

The reusable workflow `ansible.yml` gives each repository with an Ansible project one job that runs its Ansible checks in the devtools image, after it installs the collections of an optional requirements file, with the actions of the release that the repository pins.

## Requirements

### Requirement: One job checks the Ansible project of the caller
The reusable workflow `ansible.yml` SHALL run one job with the name `Ansible` on the repository of the caller, and the job SHALL fail when one of its commands fails. The job SHALL ask for the permission `contents: read` only, and SHALL set a timeout on the job and on each step.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the job `ansible` of `ci.yml`, which calls `$/.github/workflows/ansible.yml` on `tests/fixtures/ansible`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` with the conclusion `success`

#### Scenario: A project that fails the lint
- **WHEN** the commands of the job run on a copy of the fixture whose role file holds a YAML syntax error
- **THEN** `ansible-lint` exits non-zero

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

### Requirement: Library CI calls the shared Ansible checks
`ci.yml` SHALL call `$/.github/workflows/ansible.yml` on the fixture `tests/fixtures/ansible/` in the jobs `ansible` and `ansible-targets`, when a change touches the workflow, the fixture or the tools, and on each manual run. The job `gate` SHALL need both jobs and accept their skip.

#### Scenario: The gate holds the jobs
- **WHEN** `actionlint` runs on `ci.yml`
- **THEN** it exits 0, and the live check of a pull request that touches `ansible.yml` gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`

### Requirement: The job runs in the devtools image
The job `Ansible` SHALL run in a container with the devtools image when the input `container` is true, which is the default, and SHALL run on the runner with no container when it is false. It SHALL name the image as a tag with its digest in the string of `container:`, and SHALL call ansible-lint, ansible-galaxy and make from `PATH`. The job SHALL install no package, except the collections of `requirements-file`, and run no mise or uv.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the jobs `ansible` and `ansible-targets` of `ci.yml`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`

### Requirement: A requirements file installs the collections of the project
`ansible.yml` SHALL declare the `string` input `requirements-file`, a path relative to `working-directory`. When it is not empty, the job SHALL have the collections of that file in the default collections path before ansible-lint and the check targets: from the cache of an earlier run with the same file, or else from `ansible-galaxy collection install --force-with-deps -r` on that file, with the value passed through `env`. When it is empty, the job SHALL skip the install and each cache step.

#### Scenario: A playbook that needs a collection
- **WHEN** `ansible-galaxy collection install -r requirements.yml` runs in `tests/fixtures/ansible`, then `ansible-playbook --syntax-check needs-collection.yml`
- **THEN** the install exits 0 and the syntax check exits 0, while the syntax check alone exits non-zero

#### Scenario: The call of the library CI
- **WHEN** a pull request of this repository runs the job `ansible-targets` of `ci.yml`, which sets `requirements-file`
- **THEN** the live check of the steps of the job `Ansible targets / Ansible` gives the step `Install the collections` with the conclusion `success`, or `skipped` after a restore

### Requirement: An unchanged requirements file needs no answer of Ansible Galaxy
`ansible.yml` SHALL save the installed collections with `actions/cache` under a key that holds the digest of the requirements file and a digest of the home folder and the workspace of the job, and SHALL restore them on an exact match of the key only. A cache service that does not answer SHALL fail no step.

#### Scenario: A second run with the same file
- **WHEN** the job `Ansible targets / Ansible` runs a second time on one pull request
- **THEN** the live check of its steps gives `Restore the collections` with a restored cache, and `Install the collections` and `Save the collections` with the conclusion `skipped`

#### Scenario: A changed pin
- **WHEN** a commit changes a version in the requirements file
- **THEN** the key differs, and the job runs `Install the collections`
