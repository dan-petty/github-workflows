# Tasks

## 1. Select the severity that fails the step trivy

Kind: behavior. Reads: `tests/test-k8s-validate-trivy.sh`, `scripts/k8s-validate.sh`,
`.github/workflows/k8s-validate.yml`. Changes: `tests/test-k8s-validate-trivy.sh`,
`scripts/k8s-validate.sh`, `.github/workflows/k8s-validate.yml`.

- [x] 1.1 Extend `tests/test-k8s-validate-trivy.sh`: write a second render folder that holds a
  `Deployment` `demo` with the image `example.com/app:latest` (findings KSV-0014 and KSV-0118, HIGH
  only), let the helper of the step `trivy` take the render folder and `TRIVY_SEVERITY`, and add
  the cases `trivy: the default severity fails on a HIGH finding` (`TRIVY_SEVERITY` unset on that
  render, exit 1, and the output holds `KSV-0014 (HIGH)`),
  `trivy: a HIGH finding passes with TRIVY_SEVERITY=CRITICAL` (exit 0, and the output holds
  `KSV-0014 (HIGH)`), `trivy: a CRITICAL finding fails with TRIVY_SEVERITY=CRITICAL` (the render
  with KSV-0041, exit 1, and the output holds one line `KSV-0041 (CRITICAL)`) and
  `trivy: a value that the step does not select stops the step` (`TRIVY_SEVERITY` of
  `MEDIUM,HIGH,CRITICAL` and of `CRITCAL`, exit 1, and the output names the value). Correct the
  comment of the existing render: KSV-0041 is a CRITICAL finding.
  - Verification: `$ tests/test-k8s-validate-trivy.sh` exits 1 with a `FAIL` line for the case
    `trivy: a HIGH finding passes with TRIVY_SEVERITY=CRITICAL` and for the case of a value that
    the step does not select
- [x] 1.2 In `scripts/k8s-validate.sh`, read `TRIVY_SEVERITY` with the default `HIGH,CRITICAL` and
  document it with the other inputs of the header. In `check_trivy`, stop with a message that names
  the value when it is not `HIGH,CRITICAL` or `CRITICAL`; when it is `HIGH,CRITICAL`, run the one
  `trivy config --exit-code 1 --severity HIGH,CRITICAL` command of today; otherwise run the report
  scan `trivy config --exit-code 0 --severity HIGH,CRITICAL` and then the gate scan
  `trivy config --exit-code 1 --severity "$trivy_severity" --format table --output /dev/null`, both
  with the `--ignorefile` of the input and the absolute path of the render folder, in the work
  folder of the run. Add the string input `trivy-severity` with the default `HIGH,CRITICAL` to
  `.github/workflows/k8s-validate.yml` and give it to the job `Validate` as `TRIVY_SEVERITY`.
  - Verification: `$ tests/test-k8s-validate-trivy.sh` exits 0 and its output holds no line that
    starts `FAIL`
  - Verification: `$ tests/test-k8s-validate.sh` exits 0 and its output holds no line that starts
    `FAIL`
  - Verification: `$ shellcheck scripts/k8s-validate.sh tests/test-k8s-validate-trivy.sh` exits 0
  - Verification: `$ actionlint` exits 0
  - Verification: `$ zizmor --offline .github/` exits 0 and reports no finding
  - Verification: `$ yamllint --strict .github/workflows/k8s-validate.yml` exits 0

## 2. Document the input

Kind: documents. Reads: `README.md`. Changes: `README.md`.

- [x] 2.1 In the section `k8s-validate.yml` of `README.md`, add the row of `trivy-severity` to the
  input table with the two values and the default, say which `trivy config` scan decides the step,
  and that the log holds each HIGH and CRITICAL finding with either value. Change the sentence that
  names `trivy config` as `(HIGH and CRITICAL findings)` so that it no longer states a fixed
  severity that fails.
  - Verification: `$ grep -n -F 'trivy-severity' README.md` names the row of the input table and the
    text that says which scan fails the step

## Workflow follow-up

- Pending a person: the merge of this pull request, because the merge of a pull request outside
  homelab stays with a person.
- Pending an agent: after the merge, run `devops gh api
  repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs` for the CI run of the merge commit and
  `tests/test-k8s-validate-trivy.sh` in the devtools image; a second agent in a separate session
  compares the result with the four acceptance criteria of #282 and posts it in one comment on the
  pull request. The live check gives the job `K8s run / Validate` with the step `Run trivy config`
  at the conclusion `success`, and the test gives no line that starts `FAIL`. If either check fails,
  retry it 1 time, then stop and comment the evidence.
