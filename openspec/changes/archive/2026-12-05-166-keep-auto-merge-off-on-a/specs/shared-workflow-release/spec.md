## ADDED Requirements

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
