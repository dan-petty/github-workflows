# shared-workflow-release Specification

## Purpose

The outputs of the reusable release workflow `release.yml`, which a later job of a caller reads to publish the release of a run.

## Requirements

### Requirement: The release workflow gives the commit of the release
The reusable workflow `release.yml` SHALL give the output `sha` with the output `sha` of release-please for the root package: the commit of the release that the run created, else an empty value.

#### Scenario: The workflow declares the output
- **WHEN** `actionlint` and `tests/test-repository-template.sh` run in the repository
- **THEN** both exit 0, actionlint accepts the job output that `on.workflow_call.outputs.sha` reads, and the test finds each output that the release caller reads, also `sha`, declared by `release.yml`

#### Scenario: A run that creates a release
- **WHEN** a run of a caller creates the release `vX.Y.Z`
- **THEN** the live check of a later job that reads `needs.release.outputs.sha` gives the commit of `git rev-parse vX.Y.Z^{commit}`

### Requirement: The release workflow turns usage reports off
The reusable workflow `release.yml` SHALL set the environment variable `DO_NOT_TRACK` to `1` for each of its jobs.

#### Scenario: The workflow sets the variable
- **WHEN** `yq '.env.DO_NOT_TRACK' .github/workflows/release.yml` runs in the repository
- **THEN** it prints `1`

### Requirement: The step reads the live labels and the auto-merge state

The step `Enable auto-merge on the release pull request` of `.github/workflows/release.yml` MUST read the labels and the auto-merge state of each release pull request from the API with `gh pr view <number> --repo <repository> --json labels,autoMergeRequest`, and MUST read no label of the event payload.

#### Scenario: A run reads each release pull request of its list

- **WHEN** `tests/test-release-hold.sh` runs in the devtools image, and its case `mixed: each pull request gets its call` runs the script of the step with a stub `gh` on `PATH` for pull requests 7 and 8
- **THEN** The stub log holds the call `pr view 7 --repo owner/example --json labels,autoMergeRequest` and the call `pr view 8 --repo owner/example --json labels,autoMergeRequest`, each before the call `pr merge` of the same number

### Requirement: A held release pull request keeps auto-merge off

For a release pull request with the label `hold-release`, the step MUST run no `gh pr merge --auto`, and MUST run `gh pr merge <number> --repo <repository> --disable-auto` when the `autoMergeRequest` of that pull request is not null.

#### Scenario: A held pull request has auto-merge on

- **WHEN** `tests/test-release-hold.sh` runs in the devtools image, and its case `held: auto-merge on turns auto-merge off` runs the script of the step with a stub `gh` on `PATH` that reports the label `hold-release` and a non-null `autoMergeRequest` for pull request 7
- **THEN** The case prints `ok   held: auto-merge on turns auto-merge off`, and the stub log holds one call `pr merge 7 --repo owner/example --disable-auto` and no call that holds `--auto`

#### Scenario: A held pull request has auto-merge off

- **WHEN** `tests/test-release-hold.sh` runs in the devtools image, and its case `held: auto-merge off stays off` runs the script of the step with a stub `gh` on `PATH` that reports the label `hold-release` and `autoMergeRequest: null` for pull request 7
- **THEN** The case prints `ok   held: auto-merge off stays off`, the stub log holds no `pr merge` call for pull request 7, and the script exits 0

### Requirement: A release pull request without the label gets auto-merge

For each release pull request with no `hold-release` label, the step MUST run `gh pr merge <number> --repo <repository> --auto --squash`.

#### Scenario: An unheld pull request of the single pull request output gets auto-merge

- **WHEN** `tests/test-release-hold.sh` runs in the devtools image, and its case `unheld: the single pull request gets auto-merge` runs the script of the step with a stub `gh` on `PATH` that reports no `hold-release` label and `autoMergeRequest: null` for pull request 8, with an empty `RELEASE_PRS` and the object of pull request 8 in `RELEASE_PR`
- **THEN** The case prints `ok   unheld: the single pull request gets auto-merge`, and the stub log holds one call `pr merge 8 --repo owner/example --auto --squash` and no call that holds `--disable-auto`

#### Scenario: A held and an unheld pull request of one run get each their call

- **WHEN** `tests/test-release-hold.sh` runs in the devtools image, and its case `mixed: each pull request gets its call` runs the script of the step with a stub `gh` on `PATH` for pull requests 7 and 8, where 7 holds the label `hold-release` with a non-null `autoMergeRequest` and 8 holds no label
- **THEN** The case prints `ok   mixed: each pull request gets its call`, and the stub log holds the call `pr merge 7 --repo owner/example --disable-auto` and the call `pr merge 8 --repo owner/example --auto --squash`

### Requirement: The message of a missing credential names its writer
When the environment `release` lacks a credential of the release App, the step `Check the credentials of the release App` SHALL fail with a message that names the command of each missing credential and no other command: `devops tf converge` for the variable, and `devops repos onboard <repository> --confirm --only 6` for the secret. The command for the variable SHALL come first, because row 6 seals the key only into an environment that the root protects.

#### Scenario: One credential is missing
- **WHEN** `tests/test-release-credentials.sh` runs the script of the step with no variable, and then with no secret
- **THEN** each run exits 1, the first message names only `devops tf converge`, and the second one names only `devops repos onboard owner/example --confirm --only 6`

#### Scenario: Both credentials are missing
- **WHEN** the test runs the script with no variable and no secret
- **THEN** it exits 1, and the message names `devops tf converge` and then `devops repos onboard owner/example --confirm --only 6`

#### Scenario: Both credentials exist
- **WHEN** the test runs the script with the variable and the secret
- **THEN** it exits 0 and names no command
