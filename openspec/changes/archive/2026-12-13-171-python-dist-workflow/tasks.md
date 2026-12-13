# Tasks

## 1. Add the workflow and its test

Kind: behavior. Reads: `.github/workflows/lint.yml`, `.github/workflows/ghcr-retention.yml`, `tests/test-ghcr-retention.sh`. Changes: `tests/test-python-dist.sh`, `.github/workflows/python-dist.yml`.

- [x] 1.1 `tests/test-python-dist.sh` fails while `.github/workflows/python-dist.yml` does not exist, and fails when the trigger, an input, a permission, the image, the order of the steps, the pin of an action, the gate of the publish step or an install step is wrong.
  - Verification: `$ tests/test-python-dist.sh`
- [x] 1.2 `.github/workflows/python-dist.yml` has the trigger `on: workflow_call`, the inputs of the spec, and one job in the devtools image that builds, checksums, attests and uploads the distributions, and publishes the release only when `publish` is true.
  - Verification: `$ tests/test-python-dist.sh`
  - Verification: `$ actionlint .github/workflows/python-dist.yml`
  - Verification: `$ zizmor --offline .github/`

## 2. Run the test in CI and document the workflow

Kind: workflows and documents. Changes: `.github/workflows/ci.yml`, `README.md`.

- [x] 2.1 The job Changes output of `ci.yml` runs `tests/test-python-dist.sh`.
  - Verification: `$ actionlint && yamllint --strict .github/workflows/ci.yml`
- [x] 2.2 The README has the section `python-dist.yml` with a caller example under "Call the reusable workflows", lists the workflow in the layout, in the list of workflows with `runs-on` and in the table of checks, and names `gh` in "Tools".
  - Verification: `$ grep -c 'python-dist' README.md`
