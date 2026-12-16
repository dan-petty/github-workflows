# Design

## Context

`scripts/image-check.sh` is the one place that invokes Trivy for `image.yml`. `scan_one` runs the SARIF scan and, on a nonzero exit code, a table scan for each target (`scripts/image-check.sh:139-162`), and `step_scan` downloads the database once before the scans (`scripts/image-check.sh:172`). The `trivy` function mounts the caller root at `/work` and runs with `-w /work`, so Trivy's default config lookup reads the caller's root `trivy.yaml`. The workflow uploads the SARIF folder to code scanning and fails the job in the `gate` step after the upload.

The Trivy version is 0.77.0, the version of `TRIVY_IMAGE` in `.github/workflows/image.yml`. Its help gives the defaults that the issue reports: `--config` default `trivy.yaml`, `--scanners` default `[vuln,secret]`, and `--ignore-unfixed` for fixed-only output. The test `tests/test-image-check.sh` runs the script with a fake `docker` that logs each call and simulates a finding, so the scan behavior can be tested offline.

## Goals / Non-Goals

Goals:

- A caller's root `trivy.yaml` cannot change an image scan.
- Each image scan detects vulnerabilities only and ignores unfixed findings.
- A failed gate scan prints the findings table to the job log.
- The SARIF file, the status file and the gate behavior stay.

Non-goals:

- No new workflow input, and no change to the workflow's input table.
- No change to the Trivy image, the severity list, the report-only targets or the `.trivyignore.yaml` support.
- No change to the caller's ability to ignore findings with `.trivyignore.yaml`.

## Decisions

- **Hardcode the flags in `scripts/image-check.sh`, and add no workflow input.** The issue allows either hardcoded flags or inputs with these defaults. No caller needs to vary them, and AGENTS.md rule 10 makes a new workflow input a breaking change. The README input table and the `image.yml` interface stay unchanged.
- **Pass `--config /dev/null` to the database download and to each target scan.** Trivy's `--config` default is `trivy.yaml`, and the caller root is the working folder. `/dev/null` is an empty file in the Trivy container, so the config loader reads no setting. `--config ''` also disables loading, but the issue names `/dev/null`, and an empty argument is easy to lose in a shell array. The download gets the flag too, because the issue asks for every Trivy image invocation and the flag is global.
- **Pass `--scanners vuln` and `--ignore-unfixed` to each target scan.** The default scanners are `vuln,secret`, so `--scanners vuln` turns secret scanning off. `--ignore-unfixed` leaves only findings with a fix, which is what the devops-cli image-scan action passes. The severity `HIGH,CRITICAL`, the `.trivyignore.yaml` and the `--exit-code` values stay.
- **Keep the SARIF scan and add a second table scan only on a nonzero exit code.** Trivy writes one output format per run (`--format` and `--output`), and the workflow needs the SARIF file for code scanning. A second run with `--format table` and no `--output` writes the table to stdout, which the job log captures. The table run reuses the same common flags, so it shows the findings that the gate counted.
- **Write the status file before the table run, and ignore the table run's exit code.** The gate reads the status file, and the first scan's exit code is the gate. The table run runs after `echo "$code" >"$state_dir/status/$target"` and ends with `|| true`, so a table failure or timeout cannot change the gate or the SARIF file.
- **Extend the existing fake `docker` in `tests/test-image-check.sh`.** The fake already logs each call and simulates a finding with `FAKE_TRIVY_FAIL`. It gains a `--format` read and prints `TABLE <tag>` when the format is `table`, so the test can assert both the invocation and that the table reaches the step output. The test needs no Docker daemon and no network.
- **Add `scope/image` to `.github/labels.yml`.** The intake comment of #269 reports `Scope: none` for the `image` scope, and the file has no `scope/image`. The Labels workflow creates and updates each label of the file and deletes none, so the new entry reaches GitHub on the next push to `main`. The label is data for intake and changes no workflow behavior.

## Rejected alternatives

- **Add the workflow inputs `trivy-config`, `trivy-scanners` and `trivy-ignore-unfixed`, with these values as defaults.** AGENTS.md rule 10 makes a new input a breaking change, no caller needs to vary the values, and the README input table would grow for no use. The issue's expected behavior allows the flags in the script.
- **Replace the SARIF scan with `--format table`.** The workflow uploads the SARIF folder with `github/codeql-action/upload-sarif`, and `openspec/specs/shared-workflow-image/spec.md` requires one SARIF file for each target with the id `trivy-image-<target>/`. A table-only scan would remove the code-scanning analysis.
- **Run a table scan on every scan.** That doubles the Trivy runs and writes a table to the log when no finding fails the gate. The issue asks for a table when a scan fails, and the scan step has a 10-minute default timeout.
- **Print a table from the SARIF file with `jq`.** The SARIF file is already parsed for the id, but a table would need a new formatter and would not match Trivy's own table. The issue names `--format table`, and Trivy already has it.
- **Pass `--config ''` instead of `--config /dev/null`.** Trivy's help says an empty string disables loading, so both work. The issue names `/dev/null`, it is a real empty file in the container, and it is harder to lose in the argument array than an empty string.
- **Run the table scan in a separate step of `image.yml`.** The step list of a reusable workflow is fixed, and the script already has the target and tag loop, the status files and the ignore file. A separate step would need the tags and the statuses again.
- **Add `--ignore-unfixed` only to report-only targets, or add an input to keep unfixed findings.** The issue asks the gate to ignore unfixed findings, and the devops-cli image-scan action already passes `--ignore-unfixed`. An input would be a breaking change, and a caller that wants unfixed findings can run Trivy locally.
- **Change `.github/workflows/image.yml` instead of the script.** The workflow passes each input through `env` and runs the script; it has no Trivy arguments of its own. The flags belong in the one place that invokes Trivy, and the script test can assert them.

## Risks / Trade-offs

- **A second scan adds time when a gate scan fails.** → It runs only on failure, after the first scan, and Trivy's own `--timeout` (5 minutes by default) and the step's `scan-timeout-minutes` (10 minutes by default) bound it. The status file and SARIF are already written.
- **The table output interleaves with the other targets' output.** → Each target's scan is a separate process; the table names the image, and the test asserts the marker for `beta-app`. The job log still names the failing target and its findings.
- **`--ignore-unfixed` hides unfixed findings from code scanning.** → This is the issue's expected behavior and the behavior of the devops-cli image-scan action. A caller that wants unfixed findings can run Trivy locally; an input to include them would be a separate change.
- **A caller may rely on its root `trivy.yaml` for image settings.** → The issue's expected behavior is isolation, and the supported per-caller input stays `.trivyignore.yaml`. A caller that needs another setting needs a new workflow input, which is a breaking change and out of scope.
- **The fake `docker` prints a marker, not a real Trivy table.** → The test proves the invocation and that stdout reaches the step output; the live `Image / Image` job on the pull request remains the end-to-end check with the real Trivy image.

## Migration Plan

- Merge the change; the next release of this repository carries the script, and a caller gets it by updating its pin. There is no input migration and no data migration.
- Roll back by reverting the commit: the flags and the second scan are additive, and the status and SARIF contract is unchanged.

## Open Questions

None. The two questions of the refine block are decided above: hardcode the flags, and run the table only on failure.
