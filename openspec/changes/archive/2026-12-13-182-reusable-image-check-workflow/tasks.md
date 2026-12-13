# Tasks

## 1. The script of the steps

Kind: behavior. Reads: `scripts/opentofu-check.sh`, `tests/test-k8s-validate-trivy.sh`. Changes: `tests/test-image-check.sh`, `scripts/image-check.sh`, `tests/fixtures/image/`.

- [x] 1.1 Write `tests/test-image-check.sh` with a fake docker on PATH: the tag of each target, the smoke build argument `<TARGET>_IMAGE`, the smoke command, the SARIF id `trivy-image-<target>/`, the exit codes of a report-only target and of a gate target, the ignore file and the gate. It fails while the script is missing
  - Verification: `$ ! tests/test-image-check.sh`
- [x] 1.2 Write `scripts/image-check.sh` with the steps `tags`, `smoke-build`, `smoke-command`, `scan` and `gate`, and the fixture of two targets under `tests/fixtures/image/`
  - Verification: `$ tests/test-image-check.sh`
  - Verification: `$ shellcheck scripts/image-check.sh tests/test-image-check.sh`

## 2. The workflows

Kind: workflows. Reads: `.github/workflows/k8s-validate.yml`, `.github/workflows/pr-title-caller.yml`. Changes: `.github/workflows/image.yml`, `.github/workflows/image-caller.yml`, `.github/workflows/ci.yml`, `.github/zizmor.yml`.

- [x] 2.1 Add `.github/workflows/image.yml` with the nine inputs, the pinned actions and the Trivy image pinned by digest
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`
- [x] 2.2 Add `.github/workflows/image-caller.yml`, which calls the workflow of the same commit on a pull request that changes it, and add the zizmor entry for its self-repository call
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`
- [x] 2.3 Add the filter `image` and the job `image-script` to `ci.yml`, and add the job to the `needs` and the `allowed-skips` of `gate`
  - Verification: `$ actionlint`
  - Verification: `$ yamllint --strict .github tests`

## 3. Documents

Kind: documents. Changes: `README.md`.

- [x] 3.1 Add the section `image.yml` with its steps, inputs and caller permissions to `README.md`, and name the workflow in the lists of the workflows, the scripts, the fixtures, the calls of this repository, the input `runs-on` and the checks
  - Verification: `$ grep -c 'image.yml' README.md`
  - Verification: `$ scripts/private-data-scan.sh dir .`
