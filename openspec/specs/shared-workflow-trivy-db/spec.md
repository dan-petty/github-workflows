# shared-workflow-trivy-db Specification

## Purpose

The reusable workflow `trivy-db.yml` keeps one copy of the Trivy databases in the Actions cache of a repository, so the image scans of its pull requests download none.

## Requirements

### Requirement: One copy of each database in the cache
`.github/workflows/trivy-db.yml` SHALL declare `on: workflow_call` with the inputs `java-db`, `min-hours` and `runs-on`. It SHALL save the vulnerability database, and with `java-db` the Java database, in the Actions cache of the ref of its caller, under a key that ends with the `NextUpdate` of the copy.

#### Scenario: The key names the time
- **WHEN** `tests/test-trivy-db.sh` runs the step `download` with a fake docker whose database has the `NextUpdate` `2030-01-02T03:04:05Z`
- **THEN** the step prints `copy=trivy-db-20300102T0304Z` and no other line on the standard output

#### Scenario: No registry answers
- **WHEN** `tests/test-trivy-db.sh` runs the step `download` with a fake docker that exits 1
- **THEN** the step exits with a failure, so the workflow saves no copy

### Requirement: A download only when the copy gets old
The workflow SHALL download a database only when no copy has a valid key, or when the newest copy gets old in less than `min-hours` hours.

#### Scenario: The age of the newest copy
- **WHEN** `tests/test-trivy-db.sh` runs the step `need` with a copy that has 20 hours left, 12 hours left, no time left and no key
- **THEN** the step prints `needed=false` for the first copy and `needed=true` for each other one

### Requirement: Older copies leave the cache
The workflow SHALL keep the two newest copies of each database of its ref and delete the others. A request that GitHub refuses SHALL give a warning and no failure.

#### Scenario: Four copies
- **WHEN** `tests/test-trivy-db.sh` runs the step `prune` with a fake gh that lists 4 copies
- **THEN** the log of the fake holds a request that deletes for each of the two oldest copies, and no other one
