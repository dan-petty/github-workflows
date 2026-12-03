# Tasks

## 1. Run the trivy step in the work folder and note a caller ignore file

Kind: behavior. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`. Changes: `tests/test-k8s-validate-trivy.sh` (new), `scripts/k8s-validate.sh`.

- [x] 1.1 Write `tests/test-k8s-validate-trivy.sh` first. It writes a rendered ClusterRole that manages Secrets, the default `.trivyignore` of a caller root and the YAML ignore file of the cases to a folder of `mktemp -d`, and it runs the step `trivy` of `scripts/k8s-validate.sh` from the caller folder. Its cases are `trivy: a caller root .trivyignore hides no finding` with the exit 1 and the finding `KSV-0041` in the output, `trivy: a relative ignore file path applies` with `TRIVY_IGNORE_FILE=ignore.yaml` and the exit 0, and `trivy: a caller root .trivyignore gets a note` with the exit 1 and the note in the output. Make the file executable.
  - Verification: `$ tests/test-k8s-validate-trivy.sh` fails the cases of the caller root `.trivyignore` before 1.2
- [x] 1.2 Change `check_trivy` of `scripts/k8s-validate.sh`: give `--ignorefile` the absolute path of the file of the input, run `trivy config` in a subshell in the work folder with the rendered folder as an absolute path, and write the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.` when the input is empty and the current folder holds a `.trivyignore`. Update the header comment of the input `TRIVY_IGNORE_FILE` in the same file.
  - Verification: `$ tests/test-k8s-validate-trivy.sh && tests/test-k8s-validate.sh` pass each case

## 2. Run the trivy test of the caller root ignore file in CI

Kind: workflows. Reads: `.github/workflows/ci.yml`, `tests/test-k8s-validate-trivy.sh`. Changes: `.github/workflows/ci.yml`.

- [x] 2.1 Add the path `tests/test-k8s-validate-trivy.sh` to the `k8s` filter of the job `changes` of `.github/workflows/ci.yml`. Add a step `Test the trivy ignore file of the caller root` with `timeout-minutes: 3` and `run: tests/test-k8s-validate-trivy.sh` to the job `k8s-script` of the same file, after the step that runs `tests/test-k8s-validate.sh`.
  - Verification: `$ actionlint && zizmor --offline .github/` exit 0

## 3. State the trivy ignore file behavior in the README

Kind: documents. Reads: `README.md`. Changes: `README.md`.

- [x] 3.1 In `README.md`, replace the sentence `Empty gives no ignore file.` of the `trivy-ignorefile` row of the section `k8s-validate.yml` with a sentence that states that an empty input gives no ignore file, that the step `trivy` reads no `.trivyignore` of the caller root, and that the step writes a note when the caller root holds one and the input is empty. In the `K8s script` row of the table of the section `Checks`, name `tests/test-k8s-validate-trivy.sh` beside `tests/test-k8s-validate.sh`.
  - Verification: `$ grep -n trivy-ignorefile README.md` names the row, and the row says that an empty input gives no ignore file and that the step reads no `.trivyignore` of the caller root

## Criteria

- Group 1: The step exits 1 from a caller folder that holds a `.trivyignore` with an empty input, and it exits 0 with the file of the input.
- Group 2: The job `K8s script` runs the new test, and the `k8s` filter holds its path.
- Group 3: The `trivy-ignorefile` row of `README.md` and the step agree.
