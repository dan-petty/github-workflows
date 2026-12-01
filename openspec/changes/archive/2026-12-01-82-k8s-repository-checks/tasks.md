# Tasks

## 1. The runner script

Kind: behavior.

- [x] 1.1 Write `tests/test-run-checks.sh`: lines in order as make targets and as scripts, the first failed line stops the run and is named, a line that runs too long is stopped and named, and each bad line stops the run before any line runs
  - Verification: `$ tests/test-run-checks.sh` fails these cases before 1.2
- [x] 1.2 Write `scripts/run-checks.sh`
  - Verification: `$ tests/test-run-checks.sh`
- [x] 1.3 Run the test in the job `K8s script` of `ci.yml`, and add the script and the test to the filter `k8s`
  - Verification: `$ mise exec -- actionlint`

## 2. The job and the fixture

Kind: workflows.

- [x] 2.1 Add the fixture `tests/fixtures/repository-checks/`: a `mise.toml` and `mise.lock` with one tool that the root `mise.toml` does not hold, a make target that the later lines need, two more make targets and a script
  - Verification: `$ tests/fixtures/repository-checks/scripts/check-script.sh` exits 1 before the line `install-fixture` runs, and the lines of the fixture pass through `scripts/run-checks.sh` after `mise install --locked gojq` in that folder
- [x] 2.2 Add the inputs and the job `Repository checks` to `k8s-validate.yml`, and the condition of the job `Validate`
  - Verification: `$ mise exec -- actionlint` and `$ mise exec -- zizmor --offline .github/` exit 0
- [x] 2.3 Call the job on the fixture from `ci.yml`, and add it to the `needs` and the `allowed-skips` of the job `gate`
  - Verification: `$ mise exec -- actionlint` and `$ mise exec -- zizmor --offline .github/` exit 0
- [x] 2.4 Run the steps of the job on a clone of dan-petty/infra and on a clone of the second repository that the issue names, with the tools and lines of their jobs
  - Verification: each line exits 0 through `scripts/run-checks.sh`, with the tools of each `mise.lock`

## 3. Documents

Kind: documents.

- [x] 3.1 Describe in README.md the job, its inputs, the form of a line and the check name
  - Verification: `$ .venv/bin/yamllint --strict .` exits 0

## Workflow follow-up

- Live check after the push: `K8s repository checks / Repository checks`, `K8s run / Validate`, `K8s script` and `CI gate` pass on the head of the pull request.
- After the release, dan-petty/infra and the second repository replace their jobs with one call each, and change the required check names that mention the old jobs (README.md, "Repository checks").
