# Tasks

## 1. The check of the output

Kind: behavior.

- [x] 1.1 Add `tests/test-changes-output.sh`, which compares the output of the two fixture calls with the result of the event, and fails on an empty output, a string in place of a boolean and a value that the event does not give
  - Verification: `$ tests/test-changes-output.sh pull_request '{"everything":true,"nothing":false}' '{"everything":true,"nothing":false}'` exits 0, and `$ tests/test-changes-output.sh pull_request '{}' '{}'` exits 1

- [x] 1.2 Add `tests/test-changes-steps.sh`, which runs the two scripts of `changes.yml` that decide the source of the files and write the result: an event for each source, the push of a tag, a name with a hyphen and a filter named `changes`
  - Verification: `$ mise exec -- tests/test-changes-steps.sh` exits 0

## 2. The workflow and CI

Kind: other.

- [x] 2.1 Add `.github/workflows/changes.yml`: the rules of the event, the checkout, the action at a commit SHA and the JSON output
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Run the step scripts of the workflow and the action of its pin on real commit ranges of dan-petty/infra and dan-petty/homelab, for a push, a pull request, a manual run, a schedule and `all-when-not-pull-request`
  - Verification: the filters that are `true` equal the `changes` list of the action alone, and the file counts equal `git diff --name-only`
- [x] 2.3 Call the workflow in the job `changes` of `ci.yml`, read its output in the conditions of the check jobs, add the two fixture calls and the job `changes-output`, add the steps of `tests/test-changes-steps.sh` to the job `changes-output`, and add the three jobs to the gate
  - Verification: `mise exec -- actionlint` and `.venv/bin/yamllint --strict .` exit 0
- [x] 2.4 Change the scenario of the jobs with no condition in `ci-check-names`
  - Verification: `devops openspec check` exits 0

## 3. Documents

Kind: other.

- [x] 3.1 Describe in README.md the workflow, its inputs, its output, the way a caller reads one filter, and the check command
  - Verification: `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- Live check after the push: `Changes / Changes`, `Changes fixture / Changes`, `Changes fixture, all / Changes`, `Changes output` and `CI gate` pass on the head of the pull request, and the log of `Changes output` shows both outputs.
- Pending a person: after the release, the callers replace their job `changes` with the call. Each caller changes its conditions to `fromJSON(needs.changes.outputs.changes).<filter>` and its check names to `<caller job> / Changes`.
