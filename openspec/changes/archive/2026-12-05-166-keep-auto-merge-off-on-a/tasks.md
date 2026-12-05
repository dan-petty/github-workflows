# Tasks

## 1. Keep auto-merge off on a held release pull request

Kind: behavior. Reads: `.github/workflows/release.yml`, `tests/test-changes-steps.sh`. Changes: `tests/test-release-hold.sh` (new), `.github/workflows/release.yml`.

- [x] 1.1 Write `tests/test-release-hold.sh` first. It reads the script of the step `Enable auto-merge on the release pull request` from `.github/workflows/release.yml` with `yq`, writes a stub `gh` into a folder of `mktemp -d` that appends each call to a log file and prints the JSON of the case for `pr view <number> --json labels,autoMergeRequest`, and runs the script with `bash -e` with `REPOSITORY=owner/example`, `GH_TOKEN=x` and the `RELEASE_PRS` and `RELEASE_PR` of the case. Its four cases are `held: auto-merge on turns auto-merge off` (pull request 7 with the label `hold-release` and a non-null `autoMergeRequest`: one call `pr merge 7 --repo owner/example --disable-auto`, no call with `--auto`), `held: auto-merge off stays off` (pull request 7 with the label and `autoMergeRequest: null`: no `pr merge` call, exit 0), `unheld: the single pull request gets auto-merge` (empty `RELEASE_PRS` and the object of pull request 8 in `RELEASE_PR`: one call `pr merge 8 --repo owner/example --auto --squash`, no call with `--disable-auto`) and `mixed: each pull request gets its call` (pull requests 7 and 8 in `RELEASE_PRS`, 7 held with a non-null `autoMergeRequest`: the two calls above, each for its number, and the `pr view` call of a number before its `pr merge` call). Each case prints `ok   <name>` or `FAIL <name>`, and the file exits 1 when a case fails. The file runs from the root of the repository, as `tests/test-changes-steps.sh` does, removes its folder of `mktemp -d` at the end, and is executable.
  - Verification: `$ tests/test-release-hold.sh` fails the two cases of the held pull request before 1.2
- [x] 1.2 Change the script of the step `Enable auto-merge on the release pull request` of `.github/workflows/release.yml`: for each number, read the pull request with `gh pr view "$num" --repo "$REPOSITORY" --json labels,autoMergeRequest`; when its labels hold `hold-release`, run no `gh pr merge --auto` and run `gh pr merge "$num" --repo "$REPOSITORY" --disable-auto` only when `autoMergeRequest` is not null; for each other number, run `gh pr merge "$num" --repo "$REPOSITORY" --auto --squash` as before. Change the comment above the step and the comment of the header of the file, so both state the label `hold-release` and its effect.
  - Verification: `$ tests/test-release-hold.sh && actionlint && zizmor --offline .github/` exits 0

## 2. Run the test in the job template

Kind: workflows. Reads: `.github/workflows/ci.yml`. Changes: `.github/workflows/ci.yml`.

- [x] 2.1 Add `tests/test-release-hold.sh` to the `template` filter of the job `changes` of `.github/workflows/ci.yml`, beside `tests/test-repository-template.sh`. Add a step `Test the auto-merge step of the release workflow` with `timeout-minutes: 2` and `run: tests/test-release-hold.sh` to the job `template`, after the step `Render and check the template with each answer set`.
  - Verification: `$ actionlint && zizmor --offline .github/ && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict && yq -e '.jobs.template.steps[] | select(.name == "Test the auto-merge step of the release workflow")' .github/workflows/ci.yml` exits 0

## 3. Describe the hold label in the README

Kind: documents. Reads: `README.md`. Changes: `README.md`.

- [x] 3.1 In the section `release.yml` of `README.md`, add a paragraph after the paragraph that ends `Keep the key only in the environment release: the workflows of each branch can read a repository secret.` and before the YAML example: the workflow turns on auto-merge on a release pull request unless the pull request has the label `hold-release`; with that label the step runs no `gh pr merge --auto` and runs `gh pr merge --disable-auto` when auto-merge is on; a caller that does not use the label sees no change. Name the same exception in the sentence of the section `Releases` that states that the workflow turns on auto-merge.
  - Verification: `$ git grep -n 'hold-release' README.md` names the paragraph of the section `release.yml` and the sentence of the section `Releases`, and neither says that a held pull request gets auto-merge
- [x] 3.2 Add `tests/test-release-hold.sh` to the row `Repository template` of the table of the section `Checks` of `README.md`.
  - Verification: `$ git grep -n 'tests/test-release-hold.sh' README.md` names the row `Repository template`

## Criteria

- Group 1: A held pull request with auto-merge on gets `pr merge ... --disable-auto` and no `--auto`; a held pull request with auto-merge off gets no merge call; an unheld pull request gets `pr merge ... --auto --squash`.
- Group 2: The job `template` runs `tests/test-release-hold.sh`, and the `template` filter holds its path.
- Group 3: The section `release.yml` and the section `Releases` of `README.md` name the label `hold-release`, and the row `Repository template` of the table of the section `Checks` names the test.

## Workflow follow-up

- Live check after the merge: the run of `release.yml` on the next push to `main` of this repository shows the step `Enable auto-merge on the release pull request` with the call `pr view` and, for a held release pull request, the call `pr merge ... --disable-auto` in its log.
- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
- Pending a person: the release of this repository after that merge, because a release stays with a person; the pin of `release.yml` in a caller moves only with the release.
- Pending a person: the merge of the template update of `dan-petty/devops-cli`, which follows the release and moves the pin of `release.yml` to the release that holds this change.
- Live check after that update: in `dan-petty/devops-cli`, a push to `main` leaves auto-merge off on a release pull request that has the label `hold-release`, and `gh pr view <held> --repo dan-petty/devops-cli --json labels,autoMergeRequest` shows the label and `autoMergeRequest: null`, while a release pull request without the label shows a non-null `autoMergeRequest`.
