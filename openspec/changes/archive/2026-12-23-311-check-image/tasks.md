# Tasks

## 1. Run the repository checks in an image of the caller

Kind: behavior. Changes: `tests/test-container-input.sh`, `.github/workflows/k8s-validate.yml`,
`.github/renovate.json`.

- [x] 1.1 `tests/test-container-input.sh` fails when the input `check-image`, its expression, the root user or the
  step that refuses an image with no digest is missing, when a value with no digest gives the image of the caller, or when the regex manager does not read each devtools image.
  - Verification: `$ tests/test-container-input.sh`
- [x] 1.2 `k8s-validate.yml` takes `check-image`, and the regex manager reads the new line.
  - Verification: `$ tests/test-container-input.sh`
  - Verification: `$ zizmor --offline .github/`

## 2. Call the workflow with an image and with no container

Kind: workflows. Changes: `.github/workflows/ci.yml`, `tests/fixtures/repository-checks/Makefile`.

- [x] 2.1 The jobs `K8s check image` and `K8s check host` of `ci.yml` call the workflow, and `CI gate` needs them.
  - Verification: `$ actionlint`

## 3. Document the input

Kind: documents. Changes: `README.md`.

- [x] 3.1 The section "Repository checks" tells the form of the value, the tools that the image must hold and the
  runner that it needs.
  - Verification: `$ grep -n -F 'check-image' README.md`

## Workflow follow-up

- Pending a person: the merge of the pull request, because the merge of a pull request outside homelab stays with a
  person.
- The job of dan-petty/homelab that uses the input is dan-petty/homelab#1083.
