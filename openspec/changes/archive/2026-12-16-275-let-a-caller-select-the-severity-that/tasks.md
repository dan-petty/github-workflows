# Tasks

## 1. Select the severity that fails a scan

Kind: behavior. Reads: `tests/test-image-check.sh`, `scripts/image-check.sh`. Changes: `tests/test-image-check.sh`, `scripts/image-check.sh`, `.github/workflows/image.yml`.

- [x] 1.1 Extend the fake `docker` of `tests/test-image-check.sh` so a scan finds a HIGH or a CRITICAL defect only when its `--severity` holds that word, and so a scan can fail to run. Add cases: the default fails on a HIGH defect; `GATE_SEVERITY=CRITICAL` passes two targets with HIGH defects, whose SARIF files and tables hold them; `GATE_SEVERITY=CRITICAL` fails on a CRITICAL defect and names that target only; a report-only scan that cannot run fails the gate; a value other than `HIGH,CRITICAL` or `CRITICAL` fails the scan step and names the value; a report-only target with a finding prints the table.
  - Verification: `$ tests/test-image-check.sh` exits nonzero on the script of `main`, with a `FAIL` line for the gate scan on CRITICAL
- [x] 1.2 In `scripts/image-check.sh`, read `GATE_SEVERITY` (default `HIGH,CRITICAL`), make the report scan exit 0, and run the gate scan of each gate target. Add the input `gate-severity` to `.github/workflows/image.yml` and give it to the script as `GATE_SEVERITY`.
  - Verification: `$ tests/test-image-check.sh` exits 0 and its output holds no line that starts `FAIL`
  - Verification: `$ shellcheck scripts/image-check.sh tests/test-image-check.sh`
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`

## 2. Document the input

Kind: documents. Reads: `README.md`. Changes: `README.md`.

- [x] 2.1 In the `image.yml` section of `README.md`, add the row of `gate-severity` to the input table, and say which scan decides the gate and when the findings table prints.
  - Verification: `$ grep -n -F 'gate-severity' README.md`

## Workflow follow-up

- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
- Pending an agent: after the release, pin `image.yml` of `dan-petty/devops-cli` at the new tag and pass `gate-severity: CRITICAL` in dan-petty/devops-cli#10229.
