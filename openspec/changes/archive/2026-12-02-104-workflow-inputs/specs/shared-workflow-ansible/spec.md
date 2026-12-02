## ADDED Requirements

### Requirement: A requirements file installs the collections of the project
`ansible.yml` SHALL declare the `string` input `requirements-file`, a path relative to `working-directory`. When it is not empty, the job SHALL run `ansible-galaxy collection install -r` on that file, with the value passed through `env`, before ansible-lint and the check targets. When it is empty, the job SHALL skip the step.

#### Scenario: A playbook that needs a collection
- **WHEN** `ansible-galaxy collection install -r requirements.yml` runs in `tests/fixtures/ansible`, then `ansible-playbook --syntax-check needs-collection.yml`
- **THEN** the install exits 0 and the syntax check exits 0, while the syntax check alone exits non-zero

#### Scenario: The call of the library CI
- **WHEN** a pull request of this repository runs the job `ansible-targets` of `ci.yml`, which sets `requirements-file`
- **THEN** the live check of the steps of the job `Ansible targets / Ansible` gives the step `Install the collections` with the conclusion `success`

## MODIFIED Requirements

### Requirement: The job runs in the devtools image
The job `Ansible` SHALL run in a container with the devtools image, named as a tag with its digest in `container: image:`, and SHALL call ansible-lint, ansible-galaxy and make from `PATH`. The job SHALL install no package, except the collections of `requirements-file`, and run no mise or uv.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the jobs `ansible` and `ansible-targets` of `ci.yml`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`
