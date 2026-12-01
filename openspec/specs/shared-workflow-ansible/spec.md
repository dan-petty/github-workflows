# shared-workflow-ansible Specification

## Purpose

The reusable workflow `ansible.yml` gives each repository with an Ansible project one job that installs the Python tools of its lock file and runs its Ansible checks, with the actions of the release that the repository pins.

## Requirements

### Requirement: One job checks the Ansible project of the caller
The reusable workflow `ansible.yml` SHALL run one job with the name `Ansible` on the repository of the caller, and the job SHALL fail when one of its commands fails. The job SHALL ask for the permission `contents: read` only, and SHALL set a timeout on the job and on each step.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the job `ansible` of `ci.yml`, which calls `./.github/workflows/ansible.yml` on `tests/fixtures/ansible`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` with the conclusion `success`

#### Scenario: A project that fails the lint
- **WHEN** the commands of the job run on a copy of the fixture whose role file holds a YAML syntax error
- **THEN** `ansible-lint` exits non-zero

### Requirement: The tools come from the lock files of the caller
The job SHALL install uv at the version of the `mise.lock` of the caller. It SHALL install the Python tools with `uv sync --locked`, or with the make target of the input `setup-target`, and SHALL run `ansible-lint` or the make targets of the input `check-targets`.

#### Scenario: A stale lock file
- **WHEN** `uv sync --locked` runs in a copy of the fixture whose `pyproject.toml` names a version that `uv.lock` does not hold
- **THEN** the command exits non-zero

### Requirement: The caller owns every tool version
`ansible.yml` SHALL name no version of uv, ansible-core, ansible-lint or another Python tool. The only version that it names is the mise program, as the input of its pinned action.

#### Scenario: The versions come from the files of the caller
- **WHEN** `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` run on this repository
- **THEN** both exit 0, and the commands of the job on `tests/fixtures/ansible` print the uv version of the `mise.lock` of this repository

### Requirement: Inputs add the build and the test of the caller
`ansible.yml` SHALL declare the `string` inputs `working-directory`, `setup-target`, `check-targets`, `lint-directory`, `collection-directory` and `test-script`. With `collection-directory`, the job SHALL build the collection and fail when no archive results. With `test-script`, the job SHALL run that script of the caller after the checks and fail when it fails. Each command SHALL run in `working-directory`, with the `.venv/bin` folder of that directory first on `PATH`.

#### Scenario: A collection and a script
- **WHEN** the commands of the job run on `tests/fixtures/ansible` with `lint-directory` and `collection-directory` set to `collection` and `test-script` set to `test.sh`
- **THEN** each command exits 0, and `test.sh` prints `Hello, world` from the installed archive

#### Scenario: Make targets
- **WHEN** the commands of the job run on `tests/fixtures/ansible` with `setup-target` `install` and `check-targets` `syntax lint`
- **THEN** each command exits 0

#### Scenario: A failed test script
- **WHEN** the commands of the job run with a `test-script` that exits 1
- **THEN** the job commands exit non-zero

### Requirement: Library CI calls the shared Ansible checks
`ci.yml` SHALL call `./.github/workflows/ansible.yml` on the fixture `tests/fixtures/ansible/` in the jobs `ansible` and `ansible-targets`, when a change touches the workflow, the fixture or the tools, and on each manual run. The job `gate` SHALL need both jobs and accept their skip.

#### Scenario: The gate holds the jobs
- **WHEN** `mise exec -- actionlint` runs on `ci.yml`
- **THEN** it exits 0, and the live check of a pull request that touches `ansible.yml` gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`
