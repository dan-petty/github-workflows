# ci-concurrency Specification

## Purpose

The `concurrency` block that README.md states for the CI workflow of a repository: one form that cancels only the runs of a pull request, so no push run of `main` is cancelled by a newer push.

## Requirements

### Requirement: CI concurrency form

README.md SHALL state one `concurrency` block for a CI workflow that runs on pull requests and on pushes to `main`.

#### Scenario: The README states the CI concurrency block

- **WHEN** the command `grep -F -q 'group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}' README.md && grep -F -q "cancel-in-progress: \${{ github.event_name == 'pull_request' }}" README.md` runs
- **THEN** the command exits 0

### Requirement: Reason for a group per push run

README.md SHALL state that `github.run_id` gives each push run its own group, so a newer push does not cancel an older run.

#### Scenario: The README gives the reason for a group per push run

- **WHEN** the command `grep -F -q 'github.run_id' README.md && grep -F -q 'push run gets its own group' README.md && grep -F -q 'so a newer push does not cancel an older run' README.md` runs
- **THEN** the command exits 0

### Requirement: Case that needs another group

README.md SHALL state the case that needs another group: a workflow whose tag, scheduled or manual runs change one resource of a ref.

#### Scenario: The README states the case that needs another group

- **WHEN** the command `grep -F -q 'tag, scheduled or manual runs' README.md && grep -F -q 'group: ${{ github.workflow }}-${{ github.ref }}' README.md && grep -F -q 'cancel-in-progress: false' README.md` runs
- **THEN** the command exits 0
