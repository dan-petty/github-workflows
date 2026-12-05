# Proposal

## Why

Issue #166 reports that the step `Enable auto-merge on the release pull request` of
`.github/workflows/release.yml` runs `gh pr merge "$num" --repo "$REPOSITORY" --auto --squash` for each
release pull request that release-please opens or updates, and reads no label. To hold a release, a
person sets the label `hold-release` and turns auto-merge off. The next push to `main` updates the
release pull request, the step turns auto-merge on again, and GitHub merges the held release when its
checks pass. That merge is an action on the release of a caller that no person takes.

## What Changes

- Read the live labels and the auto-merge state of each release pull request with
  `gh pr view <number> --repo <repository> --json labels,autoMergeRequest`, one call for each pull
  request of the run.
- Run no `gh pr merge --auto` for a release pull request with the label `hold-release`, and run
  `gh pr merge <number> --repo <repository> --disable-auto` when its `autoMergeRequest` is not null.
- Keep `gh pr merge <number> --repo <repository> --auto --squash` for each release pull request
  without the label, so a repository that does not use the label sees no change, and the change is no
  breaking change for a caller.
- Add the test `tests/test-release-hold.sh`, which runs the script of the step with a stub `gh` on
  `PATH`, and run it in the job `template` of `.github/workflows/ci.yml`.
- Describe the label in the section `release.yml` of `README.md`, name the exception in the section
  `Releases`, and name the new test in the row `Repository template` of the table of the section
  `Checks`.
- Add three requirements to the capability `shared-workflow-release`, and carry no requirement for the
  text of `README.md`: a document alone changes no behavior that a consumer observes, so the group of
  the document runs a `git grep` verification and no test module.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-release`: The step reads the live labels and the auto-merge state, A held release
  pull request keeps auto-merge off, A release pull request without the label gets auto-merge

## Impact

- Code: `.github/workflows/release.yml`, `.github/workflows/ci.yml`
- Documents: `README.md`
- Tests: `tests/test-release-hold.sh`
- Callers: a caller that sets the label `hold-release` keeps auto-merge off on its held release pull
  request; each other caller sees no change.

## Dependencies

None.

## Feasibility

- The premise holds at the staged commit: `.github/workflows/release.yml:151` names the step
  `Enable auto-merge on the release pull request`, `.github/workflows/release.yml:166` runs
  `gh pr merge "$num" --repo "$REPOSITORY" --auto --squash` for each number with no read of a label
  and no read of the auto-merge state, and `.github/workflows/release.yml:148` holds the comment
  `Turn on auto-merge on each release pull request with the release App token.`
- The GitHub CLI of this checkout holds both commands, at `gh version 2.106.1 (2026-12-04)`:
  `gh pr view --help` lists the JSON fields `autoMergeRequest` and `labels`, and `gh pr merge --help`
  lists `--disable-auto` (`Disable auto-merge for this pull request`).
- A local run of the planned script with a stub `gh` on `PATH` (GNU bash 5.3.15, jq 1.8.2) prints
  the calls of each case. Pull request 7 with the label `hold-release` and a non-null
  `autoMergeRequest` gives `pr view 7 --repo owner/example --json labels,autoMergeRequest` and then
  `pr merge 7 --repo owner/example --disable-auto`. Pull request 8 with no label gives
  `pr merge 8 --repo owner/example --auto --squash`. Pull request 7 with `autoMergeRequest: null`
  gives the `pr view` call only, and the script exits 0. Two numbers give each call for its number.
- The JSON of the call holds both values: `gh pr view ... --json labels,autoMergeRequest` prints the
  labels as a list of objects with `name`, and `autoMergeRequest` as `null` or the object of the
  request, so one call gives the label and the state that the step branches on.
- No permission is added: the release App token gets `permission-pull-requests: write`
  (`.github/workflows/release.yml:134`), which reads the labels and turns auto-merge off.
- The test approach holds in this repository: `tests/test-changes-steps.sh` reads the script of a step
  with `yq` (line 10) and runs it with `bash -e -c` (line 27), and the job `changes-output` runs that
  file (`.github/workflows/ci.yml:139`). So the new test runs the text that a caller gets, with no
  runner and no network.
- The name of the step stays: `tests/test-repository-template.sh:656` selects the step by the name
  `Enable auto-merge on the release pull request`, so a rename fails the template test.
- The job `template` runs the new test: `.github/workflows/ci.yml:74` lists
  `.github/workflows/release.yml` in the `template` filter, the job `template`
  (`.github/workflows/ci.yml:360`) runs in the devtools image, which holds `yq`, `jq` and `bash`, and
  the gate already accepts its skip (`.github/workflows/ci.yml:420`).
- The two statements of `README.md` to change are `README.md:55` (`The workflow turns on auto-merge
  and requests review ...`) and the section `release.yml`, which starts at `README.md:539`; the row
  `Repository template` of the table of the section `Checks` is `README.md:767`.
- The commands of the `Done when` of the issue run in this checkout: `actionlint`,
  `zizmor --offline .github/`, `shellcheck` and `yamllint --strict` exit 0 on the staged tree, so a
  failure after the change comes from the change.
- The repository holds no `Makefile`, so no group runs a make target: each group runs the command
  that the table of the section `Checks` of `README.md` names for its job.
- The live check after the release is not part of this change: it needs the merge of the pull
  request, a release of this repository, a template update of `dan-petty/devops-cli` and a push to
  `main` of that repository.
- The item #168 (`feat(release): publish due repository advisories after each release`) changes
  `.github/workflows/release.yml` with a job after the release. This plan changes the step that sets
  auto-merge, so no task of the plan waits on it.

## Existing Tool Considered

GitHub CLI (`gh`, <https://github.com/cli/cli>), MIT and maintained, at the version of the runner of
the job (2.106.1 in this checkout). The alternatives check of the issue records the verdict `covers`:
`gh pr view --json labels,autoMergeRequest` reads the live labels and the auto-merge state, and
`gh pr merge --disable-auto` and `gh pr merge --auto --squash` make the two states. The step already
calls `gh` with the release App token, so the change adds no tool, no pin and no build cost. The
change builds no code and deletes no internal code: it replaces the one unconditional
`gh pr merge "$num" --repo "$REPOSITORY" --auto --squash` line of the step with a branch on the
labels and on `autoMergeRequest`.
