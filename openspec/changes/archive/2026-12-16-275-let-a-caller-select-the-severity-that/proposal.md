# Proposal

## Why

`scripts/image-check.sh` fails a gate target on a HIGH or a CRITICAL finding, and a caller cannot select the severity that fails (#275). `dan-petty/devops-cli` fails its image scans on a CRITICAL finding only (owner decision of 2026-12-16, dan-petty/devops-cli#10308) and keeps each HIGH finding in the SARIF and in the job log. So the move of its image checks to `image.yml` (dan-petty/devops-cli#7330) would bring back the HIGH gate.

## What Changes

- Add the input `gate-severity` to `.github/workflows/image.yml`, with the values `HIGH,CRITICAL` (default) and `CRITICAL`. No caller changes its pass or fail result.
- In `scripts/image-check.sh`, the scan of the SARIF file reports HIGH and CRITICAL findings and exits 0. A target with a finding, also a report-only one, prints the findings table. A last scan of each gate target, with `--severity` of `gate-severity` and `--exit-code 1`, decides the gate.
- Extend `tests/test-image-check.sh` with the cases of the new input.
- Update the `image.yml` section of `README.md`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-image`: the workflow takes `gate-severity`, the gate reads it, and the findings table prints for a gate target with a finding.

## Impact

- `.github/workflows/image.yml`
- `scripts/image-check.sh`
- `tests/test-image-check.sh`
- `README.md`

## Dependencies

None.

## Feasibility

Confirmed on 2026-12-16 with Trivy 0.77.0, the version of `TRIVY_IMAGE`.

- `ghcr.io/dan-petty/devops-cli/service:latest` holds 2 HIGH findings and 0 CRITICAL findings with a fix. The changed script with `GATE_SEVERITY=CRITICAL` gives 2 results in the SARIF file, a table and a gate that passes. With `HIGH,CRITICAL` the gate fails.
- `python:3.9.0-alpine` holds 11 CRITICAL findings in its OS packages. The gate with `CRITICAL` fails.
- The script refuses another value of `gate-severity` before the first scan, so a typo fails the job and names the value.
- The run used a shim that gives the arguments of `docker run` to the local `trivy`, with `--image-src remote`.

## Existing Tool Considered

Trivy has `--severity` and `--exit-code`, and it reads the cached layers in a second run. The change adds no tool and no parser of its own for findings: `jq` only counts the results of the SARIF file, to leave out the table of a clean image. The change deletes no file.
