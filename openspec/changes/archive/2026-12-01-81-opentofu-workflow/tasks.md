# Tasks

## 1. The script and its fixture

Kind: behavior.

- [x] 1.1 Add the fixture `tests/fixtures/opentofu/` (a module and one example with no provider) and `tests/test-opentofu-check.sh` with a case for each step, each input and each defect
  - Verification: `$ mise exec -- tests/test-opentofu-check.sh` fails before 1.2, because `scripts/opentofu-check.sh` does not exist
- [x] 1.2 Add `scripts/opentofu-check.sh` with the steps `fmt`, `tflint`, `trivy`, `validate` and `test`, and pin OpenTofu and tflint in `mise.toml` and `mise.lock`
  - Verification: `$ mise exec -- tests/test-opentofu-check.sh`

## 2. The workflow and CI

Kind: workflows.

- [x] 2.1 Add `.github/workflows/opentofu.yml`, call it from the job `opentofu` of `ci.yml` with the fixture, run the test of the script in the job `opentofu-script`, add both jobs to the filters, the `needs` and the `allowed-skips` of the gate, and add the workflow to `.github/actionlint.yaml`
  - Verification: `$ mise exec -- actionlint -ignore 'label "ubuntu-26.04" is unknown'` and `$ mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Run the commands of the job on the fixture, and in a checkout of dan-petty/infra with the inputs that its caller passes
  - Verification: `$ mise exec -- scripts/opentofu-check.sh fmt tflint trivy validate test` with the fixture inputs exits 0, and the same steps in the checkout of infra exit 0

## 3. Documents

Kind: documents.

- [x] 3.1 Describe in README.md the workflow, its inputs, the source of its tools and the check commands
  - Verification: `$ .venv/bin/yamllint --strict .` and `$ mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- dan-petty/infra replaces the job `tofu` of its `ci.yml` with a call of the workflow after the release of this change, and renames the check that it requires.
- Live check after the push: `OpenTofu run / OpenTofu`, `OpenTofu script` and `CI gate` pass on the head of the pull request.
