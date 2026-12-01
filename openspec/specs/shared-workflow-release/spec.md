# shared-workflow-release Specification

## Purpose

The outputs of the reusable release workflow `release.yml`, which a later job of a caller reads to publish the release of a run.

## Requirements

### Requirement: The release workflow gives the commit of the release
The reusable workflow `release.yml` SHALL give the output `sha` with the output `sha` of release-please for the root package: the commit of the release that the run created, else an empty value.

#### Scenario: The workflow declares the output
- **WHEN** `mise exec -- actionlint` and `mise exec -- tests/test-repository-template.sh` run in the repository
- **THEN** both exit 0, actionlint accepts the job output that `on.workflow_call.outputs.sha` reads, and the test finds each output that the release caller reads, also `sha`, declared by `release.yml`

#### Scenario: A run that creates a release
- **WHEN** a run of a caller creates the release `vX.Y.Z`
- **THEN** the live check of a later job that reads `needs.release.outputs.sha` gives the commit of `git rev-parse vX.Y.Z^{commit}`

### Requirement: The release workflow turns usage reports off
The reusable workflow `release.yml` SHALL set the environment variable `DO_NOT_TRACK` to `1` for each of its jobs.

#### Scenario: The workflow sets the variable
- **WHEN** `mise exec -- yq '.env.DO_NOT_TRACK' .github/workflows/release.yml` runs in the repository
- **THEN** it prints `1`
