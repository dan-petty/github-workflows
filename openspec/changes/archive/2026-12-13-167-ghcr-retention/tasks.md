# Tasks

## 1. Add the workflow and its test

Kind: behavior. Reads: `.github/workflows/pr-title.yml`, `.github/workflows/lint.yml`. Changes: `tests/test-ghcr-retention.sh`, `.github/workflows/ghcr-retention.yml`.

- [x] 1.1 `tests/test-ghcr-retention.sh` fails while `.github/workflows/ghcr-retention.yml` does not exist, and fails when the trigger, an input, the pin of the action, a permission or the map of an input to the action input is wrong.
  - Verification: `$ tests/test-ghcr-retention.sh`
- [x] 1.2 `.github/workflows/ghcr-retention.yml` has the trigger `on: workflow_call`, the inputs of the spec, and one job that runs `dataaxiom/ghcr-cleanup-action` at the commit of v1.3.0 with the token of the caller.
  - Verification: `$ tests/test-ghcr-retention.sh`
  - Verification: `$ actionlint .github/workflows/ghcr-retention.yml`
  - Verification: `$ zizmor --offline .github/`

## 2. Run the test in CI and document the workflow

Kind: workflows and documents. Changes: `.github/workflows/ci.yml`, `README.md`.

- [x] 2.1 The job Changes output of `ci.yml` runs `tests/test-ghcr-retention.sh`.
  - Verification: `$ actionlint && yamllint --strict .github/workflows/ci.yml`
- [x] 2.2 The README has the section `ghcr-retention.yml` with a caller example under "Call the reusable workflows", and lists the workflow in the layout, in the list of workflows with `runs-on` and in the table of checks.
  - Verification: `$ grep -c 'ghcr-retention' README.md`
