# Tasks

## 1. Run the trivy step in the work folder and note a caller ignore file

Kind: other. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`. Changes: `tests/test-k8s-validate-trivy.sh` (new), `scripts/k8s-validate.sh`.

- [ ] 1.1 Write the new test `tests/test-k8s-validate-trivy.sh` first. It writes a rendered ClusterRole that manages Secrets and the YAML ignore file of the cases to a work folder of `mktemp -d`, and it runs the step `trivy` of `scripts/k8s-validate.sh` from a caller folder that holds a `.trivyignore` with the ID `KSV-0041`. Its three cases are `trivy: a caller root .trivyignore hides no finding` with the exit 1, `trivy: a relative ignore file path applies` with `TRIVY_IGNORE_FILE=ignore.yaml` and the exit 0, and `trivy: a caller root .trivyignore gets a note`. Make the file executable. Then change `check_trivy` of `scripts/k8s-validate.sh`: give `--ignorefile` the absolute path of the file of the input, run `trivy config` in a subshell in the work folder with the rendered folder as an absolute path, and write the note when the input is empty and the current folder holds a `.trivyignore`. Update the header comment of the input `TRIVY_IGNORE_FILE` in the same file
  - Verification: `$ uv run devops ci test tests/test-k8s-validate-trivy.sh` passes

## 2. Run the trivy test of the caller root ignore file in CI

Kind: other. Reads: `.github/workflows/ci.yml`, `tests/test-k8s-validate-trivy.sh`. Changes: `.github/workflows/ci.yml`.

- [ ] 2.1 Add the path `tests/test-k8s-validate-trivy.sh` to the `k8s` filter of the job `changes` of `.github/workflows/ci.yml`. Add a step `Test the trivy ignore file of the caller root` with `timeout-minutes: 3` and `run: tests/test-k8s-validate-trivy.sh` to the job `k8s-script` of the same file, after the step that runs `tests/test-k8s-validate.sh`
  - Verification: `$ uv run devops ci --check --only actionlint,zizmor` passes

## 3. State the trivy ignore file behavior in the README

Kind: other. Reads: `README.md`. Changes: `README.md`.

- [ ] 3.1 In `README.md`, replace the sentence `Empty gives no ignore file.` of the `trivy-ignorefile` row of the section `k8s-validate.yml` with a sentence that states that an empty input gives no ignore file, that the step `trivy` reads no `.trivyignore` of the caller root, and that the step writes a note when the caller root holds one and the input is empty. In the `K8s script` row of the table of the section `Checks`, name `tests/test-k8s-validate-trivy.sh` beside `tests/test-k8s-validate.sh`
  - Verification: `$ uv run devops ci docs` passes
- [ ] 3.2 Edit the `trivy-ignorefile` row and the `K8s script` row of `README.md`
  - Verification: `$ uv run devops ci docs` passes
