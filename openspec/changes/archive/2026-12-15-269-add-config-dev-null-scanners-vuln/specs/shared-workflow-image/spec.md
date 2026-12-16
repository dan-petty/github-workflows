## ADDED Requirements

### Requirement: Trivy config isolation
The scan step of `scripts/image-check.sh` SHALL pass `--config /dev/null` to every Trivy image invocation, including the database download.

#### Scenario: Every Trivy invocation ignores the caller config
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each Trivy invocation, and the scan of `beta-app` finds a defect
- **THEN** the docker log shows `--config /dev/null` on the `--download-db-only` invocation, on the SARIF scan of `alpha` and `beta-app`, and on the table scan of `beta-app`

### Requirement: Vulnerability scanner only
The scan step SHALL pass `--scanners vuln` to each Trivy image target scan.

#### Scenario: Secret scanning is off
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each Trivy invocation, and the scan of `beta-app` finds a defect
- **THEN** the docker log shows `--scanners vuln` on the SARIF scan of `alpha` and `beta-app`, and on the table scan of `beta-app`

### Requirement: Ignore unfixed findings
The scan step SHALL pass `--ignore-unfixed` to each Trivy image target scan.

#### Scenario: An unfixed finding does not fail the gate
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each Trivy invocation, and the scan of `beta-app` finds a defect
- **THEN** the docker log shows `--ignore-unfixed` on the SARIF scan of `alpha` and `beta-app`, and on the table scan of `beta-app`

### Requirement: Findings table on failure
The scan step SHALL run a second Trivy image scan with `--format table` and no `--output` for a target whose SARIF scan exits with a nonzero code, and SHALL keep the SARIF file and the exit code of the first scan.

#### Scenario: A failed gate scan prints a table
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with a fake docker whose SARIF scan of the gate target `beta-app` exits 1
- **THEN** the docker log shows a second Trivy image invocation for `beta-app` with `--format table` and no `--output`, and the output of the step holds the table line that the fake docker prints

#### Scenario: A failed gate scan keeps its artifacts
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with a fake docker whose SARIF scan of the gate target `beta-app` exits 1
- **THEN** the SARIF file of `beta-app` has the id `trivy-image-beta-app/` and the status file of `beta-app` holds `1`

#### Scenario: A report-only target with findings prints no table
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with the report-only target `alpha` and a fake docker whose scan of `alpha` finds a defect
- **THEN** the docker log shows no `--format table` invocation for `alpha` and the step exits 0
