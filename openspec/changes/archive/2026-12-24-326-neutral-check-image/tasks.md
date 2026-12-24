# Tasks

## 1. A neutral image for the test of the input

Kind: workflows. Changes: `.github/workflows/ci.yml`, `tests/fixtures/repository-checks/Makefile`.

- [x] 1.1 The target `check-image` looks for the user `coder`, and the job pins the public image
  - Verification: `$ actionlint && zizmor --offline .github/`
- [x] 1.2 The fixture fails on a host without that user
  - Verification: `$ scripts/run-checks.sh tests/fixtures/repository-checks $'install-fixture 1\ncheck-image 1'` exits 1

## Workflow follow-up

- Pending the checks of the pull request: `K8s check image / Repository checks` passes in the new image.
