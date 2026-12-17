## ADDED Requirements

### Requirement: The workflow takes the severity that fails trivy config
`.github/workflows/k8s-validate.yml` SHALL declare the string input `trivy-severity` with the default `HIGH,CRITICAL`, and the job `Validate` SHALL give its value to the step `Run trivy config` as `TRIVY_SEVERITY`. With the input unset, the step SHALL fail on a HIGH or a CRITICAL finding, as it does with no such input.

#### Scenario: actionlint accepts the input
- **WHEN** an agent runs `actionlint`, `shellcheck scripts/k8s-validate.sh tests/test-k8s-validate-trivy.sh`, `zizmor --offline .github/` and `yamllint --strict .github/workflows/k8s-validate.yml` in the devtools image
- **THEN** each command exits 0

#### Scenario: The default call of the fixture still passes
- **WHEN** `ci.yml` calls `$/.github/workflows/k8s-validate.yml` with no `trivy-severity`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the step `Run trivy config` of `K8s run / Validate` the conclusion `success`

### Requirement: The step trivy fails on the severities that the caller selects
The step `trivy` of `scripts/k8s-validate.sh` SHALL fail on a finding of the severities of `TRIVY_SEVERITY` only: `HIGH,CRITICAL` when the value is empty or unset, or `CRITICAL`. It SHALL stop with a failure that names the value when `TRIVY_SEVERITY` is another value.

#### Scenario: An unset value fails on a HIGH finding
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY` unset on a render whose findings are HIGH only
- **THEN** The case prints `ok   trivy: the default severity fails on a HIGH finding`, and the step exits 1

#### Scenario: A HIGH finding passes a CRITICAL gate
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render whose findings are HIGH only
- **THEN** The case prints `ok   trivy: a HIGH finding passes with TRIVY_SEVERITY=CRITICAL`, and the step exits 0

#### Scenario: A CRITICAL finding fails a CRITICAL gate
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render that holds the CRITICAL finding KSV-0041
- **THEN** The case prints `ok   trivy: a CRITICAL finding fails with TRIVY_SEVERITY=CRITICAL`, and the step exits 1

#### Scenario: A value that the step does not select
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY` of `MEDIUM,HIGH,CRITICAL` and of `CRITCAL`
- **THEN** The case prints `ok   trivy: a value that the step does not select stops the step`, and the step exits 1 with its output naming the value

### Requirement: The step trivy keeps each finding of the render in its log
The step `trivy` of `scripts/k8s-validate.sh` SHALL print each HIGH and CRITICAL finding of the render in its output for either value of `TRIVY_SEVERITY`, and SHALL print each CRITICAL finding once.

#### Scenario: A HIGH finding reaches the log under a CRITICAL gate
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render whose findings are HIGH only
- **THEN** The output of the step holds `KSV-0014 (HIGH)`, and the step exits 0

#### Scenario: A CRITICAL finding reaches the log when the gate fails
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render that holds the CRITICAL finding KSV-0041
- **THEN** The output of the step holds one line `KSV-0041 (CRITICAL)`, and the step exits 1
