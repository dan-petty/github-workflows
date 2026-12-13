## MODIFIED Requirements

### Requirement: One job checks the Ansible project of the caller
The reusable workflow `ansible.yml` SHALL run one job with the name `Ansible` on the repository of the caller, and the job SHALL fail when one of its commands fails. The job SHALL ask for the permission `contents: read` only, and SHALL set a timeout on the job and on each step.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the job `ansible` of `ci.yml`, which calls `$/.github/workflows/ansible.yml` on `tests/fixtures/ansible`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` with the conclusion `success`

#### Scenario: A project that fails the lint
- **WHEN** the commands of the job run on a copy of the fixture whose role file holds a YAML syntax error
- **THEN** `ansible-lint` exits non-zero

### Requirement: Library CI calls the shared Ansible checks
`ci.yml` SHALL call `$/.github/workflows/ansible.yml` on the fixture `tests/fixtures/ansible/` in the jobs `ansible` and `ansible-targets`, when a change touches the workflow, the fixture or the tools, and on each manual run. The job `gate` SHALL need both jobs and accept their skip.

#### Scenario: The gate holds the jobs
- **WHEN** `actionlint` runs on `ci.yml`
- **THEN** it exits 0, and the live check of a pull request that touches `ansible.yml` gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`
