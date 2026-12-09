# Tasks

## 1. Add the input container

Kind: behavior. Reads: `.github/workflows/ansible.yml`, `.github/workflows/k8s-validate.yml`, `.github/renovate.json`, `tests/test-container-input.sh`. Changes: the same files.

- [x] 1.1 `tests/test-container-input.sh` fails when a workflow has no input `container`, when its `container:` is not the expression with a pinned image, or when the Renovate manager or rule is missing.
  - Verification: `$ tests/test-container-input.sh`
- [x] 1.2 `ansible.yml` and `k8s-validate.yml` take the input `container` and use the expression, and `renovate.json` reads it with a regex manager and a `fix(deps):` rule.
  - Verification: `$ tests/test-container-input.sh`

## 2. Run the test in CI and document the input

Kind: workflows and documents. Changes: `.github/workflows/ci.yml`, `README.md`.

- [x] 2.1 The job Changes output of `ci.yml` runs `tests/test-container-input.sh`.
  - Verification: `$ actionlint && yamllint --strict .`
- [x] 2.2 The README documents the input in the section "Call the reusable workflows", the two input tables and the table of checks.
  - Verification: `$ grep -c 'container' README.md`
