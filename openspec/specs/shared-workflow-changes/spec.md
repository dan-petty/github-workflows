# shared-workflow-changes Specification

## Purpose

The reusable workflow `changes.yml` gives each repository one job that finds the path filters that a change touches, with one rule for each event, and one JSON output that later jobs read.

## Requirements

### Requirement: One job gives the filters that a change touches
The reusable workflow `changes.yml` SHALL run one job with the name `Changes` that runs dorny/paths-filter on the input `filters` and gives the output `changes`: one JSON object that maps the name of each filter to a boolean. A caller SHALL read one filter with `fromJSON(needs.<job>.outputs.changes).<filter>`. When the job fails, the output SHALL be `{}`.

#### Scenario: The output of a pull request
- **WHEN** a pull request of this repository runs the job `changes-fixture` of `ci.yml`
- **THEN** the live check of the job `Changes output` gives the conclusion `success`, and the output is `{"everything":true,"nothing":false}`

#### Scenario: The output is valid for each caller
- **WHEN** `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` run
- **THEN** they report no error for the calls and the conditions of `ci.yml`

#### Scenario: The check of the output
- **WHEN** `tests/test-changes-output.sh pull_request '{"everything":true,"nothing":false}' '{"everything":true,"nothing":false}'` runs
- **THEN** it exits 0, and it exits 1 for an output that holds a string, a missing filter or a value that the event does not give

### Requirement: The workflow reads the changed files by the event
The workflow SHALL read the files of a pull request (`pull_request`, `pull_request_target`) with the API and no checkout. It SHALL read the files of a push and of a merge group with git, in a checkout with the history of the input `fetch-depth`. For each other event, for the push of a tag, and for a push and a merge group when the input `all-when-not-pull-request` is `true`, it SHALL give each filter as `true` and compare no file.

#### Scenario: A push of this repository
- **WHEN** a push to `main` runs the job `changes-fixture` of `ci.yml`
- **THEN** the live check of the job `Changes output` gives the conclusion `success`: `everything` is `true` and `nothing` is `false` for the call with the defaults, and both are `true` for the call with `all-when-not-pull-request`

#### Scenario: A tag and a filter named changes
- **WHEN** `mise exec -- tests/test-changes-steps.sh` runs
- **THEN** it exits 0: the push of a tag reads no file, each filter is `true`, and a filter named `changes` fails the step that writes the result

#### Scenario: A manual run
- **WHEN** a manual run of `ci.yml` runs the two fixture calls
- **THEN** the live check of the job `Changes output` gives the conclusion `success`, and each filter of each call is `true`

### Requirement: A filter named changes is refused
The step that writes the result SHALL fail for a filter named `changes`, because the name is also the output of the action that lists the matches.

#### Scenario: A filter named changes
- **WHEN** `mise exec -- tests/test-changes-steps.sh` gives the step a filter named `changes`
- **THEN** the step exits 1 and writes no result

### Requirement: The caller sets the filters and their rule
The workflow SHALL declare the required `string` input `filters`, the `string` input `predicate-quantifier` (default `some`), the `boolean` input `all-when-not-pull-request` (default `false`), the `number` input `fetch-depth` (default `20`) and the `string` input `runs-on`. It SHALL pass `predicate-quantifier` to the action, and the action SHALL fail on a value that it does not know. Empty `runs-on` SHALL select the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: The quantifier every
- **WHEN** the job `changes-fixture` of `ci.yml` runs with `predicate-quantifier: every` on a pull request
- **THEN** the filter `nothing`, whose two patterns no file matches together, is `false`

#### Scenario: A caller passes the inputs
- **WHEN** a caller workflow passes each input to `./.github/workflows/changes.yml`
- **THEN** `mise exec -- actionlint` on that caller reports no error

### Requirement: The job runs with the least permissions and pinned actions
The job SHALL ask for the permissions `contents: read` and `pull-requests: read` only, SHALL set `timeout-minutes` and `DO_NOT_TRACK`, and SHALL run each action at a commit SHA.

#### Scenario: The workflow is valid
- **WHEN** `mise exec -- zizmor --offline .github/` runs
- **THEN** it exits 0
