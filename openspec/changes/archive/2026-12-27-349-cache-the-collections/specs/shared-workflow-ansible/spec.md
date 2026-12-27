## MODIFIED Requirements

### Requirement: A requirements file installs the collections of the project
`ansible.yml` SHALL declare the `string` input `requirements-file`, a path relative to `working-directory`. When it is not empty, the job SHALL have the collections of that file in the default collections path before ansible-lint and the check targets: from the cache of an earlier run with the same file, or else from `ansible-galaxy collection install --force-with-deps -r` on that file, with the value passed through `env`. When it is empty, the job SHALL skip the install and each cache step.

#### Scenario: A playbook that needs a collection
- **WHEN** `ansible-galaxy collection install -r requirements.yml` runs in `tests/fixtures/ansible`, then `ansible-playbook --syntax-check needs-collection.yml`
- **THEN** the install exits 0 and the syntax check exits 0, while the syntax check alone exits non-zero

#### Scenario: The call of the library CI
- **WHEN** a pull request of this repository runs the job `ansible-targets` of `ci.yml`, which sets `requirements-file`
- **THEN** the live check of the steps of the job `Ansible targets / Ansible` gives the step `Install the collections` with the conclusion `success`, or `skipped` after a restore

## ADDED Requirements

### Requirement: An unchanged requirements file needs no answer of Ansible Galaxy
`ansible.yml` SHALL save the installed collections with `actions/cache` under a key that holds the digest of the requirements file and a digest of the home folder and the workspace of the job, and SHALL restore them on an exact match of the key only. A cache service that does not answer SHALL fail no step.

#### Scenario: A second run with the same file
- **WHEN** the job `Ansible targets / Ansible` runs a second time on one pull request
- **THEN** the live check of its steps gives `Restore the collections` with a restored cache, and `Install the collections` and `Save the collections` with the conclusion `skipped`

#### Scenario: A changed pin
- **WHEN** a commit changes a version in the requirements file
- **THEN** the key differs, and the job runs `Install the collections`
