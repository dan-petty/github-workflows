## ADDED Requirements

### Requirement: Selectable gate severity
`.github/workflows/image.yml` SHALL take the string input `gate-severity` with the default `HIGH,CRITICAL` and give it to the script as `GATE_SEVERITY`. The scan step SHALL fail on a value other than `HIGH,CRITICAL` or `CRITICAL`. The gate of a target SHALL fail on a finding of one of these severities only. The SARIF file and the findings table SHALL hold the HIGH and CRITICAL findings for each value.

#### Scenario: A value that the report does not cover
- **WHEN** `tests/test-image-check.sh` runs `scan` with `GATE_SEVERITY` of `MEDIUM,HIGH,CRITICAL`, `HIGH` or `CRITCAL`
- **THEN** the step `scan` exits with a failure and its message names the value

#### Scenario: The default fails on a HIGH finding
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with no `GATE_SEVERITY` and a gate target with a HIGH finding
- **THEN** the step `gate` exits with a failure

#### Scenario: A HIGH finding passes a CRITICAL gate
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with `GATE_SEVERITY=CRITICAL` and gate targets with HIGH findings only
- **THEN** the step `gate` exits 0, and each SARIF file and the step output of `scan` hold the finding

#### Scenario: A CRITICAL finding fails a CRITICAL gate
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with `GATE_SEVERITY=CRITICAL` and a gate target with a CRITICAL finding
- **THEN** the step `gate` exits with a failure and its message names that target only

## MODIFIED Requirements

### Requirement: Workflow call interface
`.github/workflows/image.yml` SHALL declare `on: workflow_call` with the inputs `bake-file`, `targets`, `smoke-dockerfile`, `smoke-command`, `report-only-targets`, `gate-severity`, `runs-on`, `timeout-minutes`, `build-timeout-minutes` and `scan-timeout-minutes`, and SHALL run one job for all targets of a call.

#### Scenario: actionlint accepts the new workflow
- **WHEN** an agent runs `actionlint` in the devtools image
- **THEN** actionlint exits with status 0 and reports no error for `.github/workflows/image.yml` and `.github/workflows/image-caller.yml`

### Requirement: Report-only targets and the gate
A target in `report-only-targets` SHALL get no scan with `--exit-code 1`. Each other target SHALL get a gate scan with `--exit-code 1`. A failed gate scan, a scan that did not finish and a scan with no result SHALL fail the job only after the SARIF upload.

#### Scenario: The exit codes
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with one report-only target
- **THEN** the docker log shows `--exit-code 0` for that target and `--exit-code 1` for the other, and the step exits 0

#### Scenario: A gate target with a finding
- **WHEN** `tests/test-image-check.sh` runs the step `gate` after a scan in which a gate target has a finding
- **THEN** the step exits with a failure and its message names that target

#### Scenario: A report-only target with a finding
- **WHEN** `tests/test-image-check.sh` runs the step `gate` after a scan in which only the report-only target has a finding
- **THEN** the step exits 0

#### Scenario: A scan that cannot run
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with a report-only target whose scan cannot run
- **THEN** the step `gate` exits with a failure

#### Scenario: A scan with no result
- **WHEN** `tests/test-image-check.sh` runs the step `gate` with no scan
- **THEN** the step exits with a failure

### Requirement: Findings table on failure
The scan step SHALL run a Trivy image scan with `--format table` and no `--output` for each target whose SARIF file holds a finding or whose SARIF scan did not finish, also a report-only target, and SHALL keep the SARIF file.

#### Scenario: A failed gate scan prints a table
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with a fake docker whose scan of the gate target `beta-app` finds a defect
- **THEN** the docker log shows a Trivy image invocation for `beta-app` with `--format table` and no `--output`, and the output of the step holds the table line that the fake docker prints

#### Scenario: A failed gate scan keeps its artifacts
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with a fake docker whose scan of the gate target `beta-app` finds a defect
- **THEN** the SARIF file of `beta-app` has the id `trivy-image-beta-app/` and the status file of `beta-app` holds `1`

#### Scenario: A report-only target with findings prints a table
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with the report-only target `alpha` and a fake docker whose scan of `alpha` finds a defect
- **THEN** the docker log shows a `--format table` invocation for `alpha` and the step exits 0
