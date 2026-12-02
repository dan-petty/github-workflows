## RENAMED Requirements
- FROM: `### Requirement: The tools come from the lock files of the caller`
- TO: `### Requirement: uv comes from the library lock and the Python tools from the lock of the caller`

## MODIFIED Requirements

### Requirement: uv comes from the library lock and the Python tools from the lock of the caller
The job SHALL install uv with `mise install --locked` from the `mise.toml` and `mise.lock` of the commit of the workflow, and mise SHALL read no config file of the caller. It SHALL install the Python tools with `uv sync --locked`, or with the make target of the input `setup-target`, and SHALL run `ansible-lint` or the make targets of the input `check-targets`.

#### Scenario: A stale lock file
- **WHEN** `uv sync --locked` runs in a copy of the fixture whose `pyproject.toml` names a version that `uv.lock` does not hold
- **THEN** the command exits non-zero

#### Scenario: A caller with no mise file
- **WHEN** a pull request of this repository runs the job `ansible` of `ci.yml` on `tests/fixtures/ansible`, which holds no `mise.toml` and no `mise.lock`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` with the conclusion `success`

## REMOVED Requirements

### Requirement: The caller owns every tool version
**Reason**: The commit of the workflow owns the version of uv, and the caller owns the version of each Python tool.
**Migration**: See the requirement "uv comes from the library lock and the Python tools from the lock of the caller".
