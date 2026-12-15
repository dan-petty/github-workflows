# Proposal

## Why

Issue #269 reports that a caller's image check failed: `scripts/image-check.sh` loaded the caller's root `trivy.yaml`, enabled secret scanning beside vulnerability scanning, and counted unfixed Debian vulnerabilities, so the gate failed. The script wrote only SARIF, so the job log named no finding.

## What Changes

- In `scripts/image-check.sh`, pass `--config /dev/null` to the `trivy image --download-db-only` invocation and to each `trivy image` target scan, so a caller's root `trivy.yaml` cannot change an image scan.
- Pass `--scanners vuln` and `--ignore-unfixed` to each target scan, so secret scanning is off and an unfixed HIGH or CRITICAL finding does not fail the gate.
- Keep the SARIF scan as the gate scan. When it exits nonzero, run a second `trivy image` scan for that target with `--format table` and no `--output`, after the status file is written, so the job log names the findings. The SARIF file and the first exit code stay.
- Extend `tests/test-image-check.sh`, with its existing fake docker, to assert each flag, the table run, the status files and the SARIF id.
- Update the `image.yml` section of `README.md` to name the flags and the table.
- Add the label `scope/image` to `.github/labels.yml`, because the intake comment of #269 reports that the `image` scope has no label.
- Change no workflow input: the flags are hardcoded in the script, so the change is not breaking and the input table of `image.yml` stays.
- The change fits one pull request.
- The change alters behavior that a consumer observes, the scan flags and the job log, so it carries a spec delta for `shared-workflow-image` and does not set `skip_specs`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-image`: add requirements for Trivy config isolation, vulnerability-only scanning, ignored unfixed findings, and the findings table on failure. The existing requirements, including the SARIF upload and the gate, stay.

## Impact

- `scripts/image-check.sh`
- `tests/test-image-check.sh`
- `README.md`
- `.github/labels.yml`

## Dependencies

None.

## Feasibility

- `scripts/image-check.sh:145-146` holds the SARIF invocation of the issue, and `scripts/image-check.sh:163` holds `trivy image --download-db-only`. `git show v0.20.2:scripts/image-check.sh` and `git show v0.21.0:scripts/image-check.sh` hold the same two commands at lines 145 and 163, so the issue's quote is exact for both releases.
- `trivy --version` prints `Version: 0.77.0`, the version of `TRIVY_IMAGE` in `.github/workflows/image.yml`. `trivy image --help` of that version prints `-c, --config string config path (empty string disables loading) (default "trivy.yaml")`, so an unset `--config` reads `trivy.yaml` from the working folder, which the `trivy` function mounts as the caller root (`-v "$PWD:/work:ro" -w /work`). It prints `--scanners strings ... (default [vuln,secret])`, so `--scanners vuln` is needed to turn secret scanning off. It prints `--ignore-unfixed display only fixed vulnerabilities`, `-f, --format string`, `-o, --output string output file name` and `--download-db-only`, so the flags and the second table run exist in the version that the workflow uses.
- The nonzero code does not fail the `scan` step: `scripts/image-check.sh:152` writes the code to `STATE_DIR/status/<target>`, and `step_gate` reads it at `scripts/image-check.sh:179-185` and returns the failure. The issue's "failed the scan step" is therefore the step `Fail on a scan`. The fix is the same, and the plan keeps the status and gate contract.
- `tests/test-image-check.sh:180` already runs the scan case with the gate target `beta-app` and the report-only target `alpha`, and the fake docker at lines 40-51 records each call and exits with the `--exit-code` value. The plan extends that fake and that case, and the test needs no Docker daemon and no network, so its scenarios run offline.
- `.github/labels.yml:10-20` holds `scope/ci`, `scope/deps` and `scope/docs` and no `scope/image`; the intake comment of #269 reports `Scope: none` for the `image` scope. The header at `.github/labels.yml:1-8` says the Labels workflow creates and updates each label of the file and deletes none, so a new entry is safe.
- The live run `49457953371` and the caller `dan-petty/devops-cli#10130` are not in this checkout, so the plan does not reproduce the caller's root `trivy.yaml` or the job log. The local Trivy help confirms the default config path and the default scanners that the issue reports, and the post-merge check runs the offline test on `main`.

## Existing Tool Considered

The alternatives block of #269 records the verdict in-use for Trivy (Apache-2.0, maintained) at `https://deps.dev/go/github.com%2Faquasecurity%2Ftrivy`, and the plan uses Trivy and changes only its flags. The change builds no tool and deletes no internal code: it replaces the two Trivy argument lists in `scan_one` and `step_scan` with lists that carry the flags, and adds one table invocation on failure.
