# Proposal

## Why

The step `Run trivy config` of `.github/workflows/k8s-validate.yml` runs
`trivy config --exit-code 1 --severity HIGH,CRITICAL` (`scripts/k8s-validate.sh:322`), so a HIGH
finding fails the job `Validate`, and a caller has no input that selects the severity that fails
(#282). On 2026-12-17 the owner asked that the security scans of a caller repository fail only on
CRITICAL findings. That step is a gate that the repository cannot change, while `image.yml` already
gives its caller the input `gate-severity` for its image scan.

## What Changes

- Add the string input `trivy-severity` to `.github/workflows/k8s-validate.yml`, with the default
  `HIGH,CRITICAL`, and give it to the step `Run trivy config` as `TRIVY_SEVERITY`. The default runs
  the one `trivy config` command that the step runs today, with the same arguments, so no caller
  changes its pass or fail result and its log gains no line. The change is no breaking change: no
  caller passes the new input.
- In `scripts/k8s-validate.sh`, `TRIVY_SEVERITY` selects the severities that fail the step:
  `HIGH,CRITICAL` when the value is empty or unset, or `CRITICAL`. The step stops with an error that
  names the value when it is another value.
- With `CRITICAL`, the step runs a report scan of HIGH and CRITICAL findings with `--exit-code 0`,
  so the log shows each HIGH finding, and then a gate scan with `--severity CRITICAL --exit-code 1`
  and `--output /dev/null`, which decides the step and prints no second copy of a finding.
- Extend `tests/test-k8s-validate-trivy.sh` with a render whose findings are HIGH only, and with the
  cases of an unset `TRIVY_SEVERITY`, of `CRITICAL` on each render, and of a value that the step
  does not select.
- Update the `k8s-validate.yml` section of `README.md`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: the workflow takes the input `trivy-severity`, the step `trivy`
  fails on the severities of that input only, and it prints each HIGH and CRITICAL finding of the
  render with either value.

## Impact

- `.github/workflows/k8s-validate.yml`
- `scripts/k8s-validate.sh`
- `tests/test-k8s-validate-trivy.sh`
- `README.md`

## Feasibility

**Premise verdict:** holds

Confirmed on 2026-12-17 against the checkout at e615fb4, with Trivy 0.77.0, the version of the
devtools image (`.github/workflows/image.yml:113` pins
`ghcr.io/aquasecurity/trivy:0.77.0@sha256:...`, and the comment at line 111 says `Its tag is the
version of trivy in the devtools image`).

- The premise holds. `.github/workflows/k8s-validate.yml:171` runs `"$K8S_VALIDATE" trivy` in the
  step `Run trivy config`, and `scripts/k8s-validate.sh:322` runs
  `(cd "$work" && trivy config --exit-code 1 --severity HIGH,CRITICAL "${ignore[@]}" "$(absolute "$RENDERED")")`.
  The inputs of the workflow (lines 38 to 104) declare no input that selects a severity, and the job
  `Validate` gives the script only the inputs of `env` at lines 130 to 139.
- Trivy 0.77.0 on a render whose findings are HIGH only (a `Deployment` `demo` with the image
  `example.com/app:latest`: KSV-0014 and KSV-0118, 3 findings, none of them CRITICAL):
  - `trivy config --exit-code 1 --severity HIGH,CRITICAL` exits 1 and prints `KSV-0014 (HIGH)`.
  - `trivy config --exit-code 1 --severity CRITICAL` exits 0 and prints no finding.
  - `trivy config --exit-code 0 --severity HIGH,CRITICAL` exits 0 and prints `KSV-0014 (HIGH)`.
- Trivy 0.77.0 on the render of the existing test (a `ClusterRole` `demo-controller`: KSV-0041,
  CRITICAL):
  - `trivy config --exit-code 1 --severity CRITICAL --format table --output /dev/null` exits 1 and
    prints no report, so the gate scan decides the step and prints no second copy of the finding.
- A copy of the changed `check_trivy`, run outside the repository, gives each criterion of #282:
  unset `TRIVY_SEVERITY` on the HIGH-only render exits 1; `TRIVY_SEVERITY=CRITICAL` on that render
  exits 0 and its output holds `KSV-0014 (HIGH)`; `TRIVY_SEVERITY=CRITICAL` on the KSV-0041 render
  exits 1 and its output holds one `KSV-0041 (CRITICAL)` line; `TRIVY_SEVERITY` of
  `MEDIUM,HIGH,CRITICAL` and of `CRITCAL` exit 1 and name the value.
- The step must refuse a value outside the two itself, because trivy accepts any of its own
  severities: `--severity MEDIUM,HIGH,CRITICAL` would fail the step on a MEDIUM finding that the
  report scan of HIGH and CRITICAL findings does not print, and trivy's own error for a bad value
  names the flag rather than the input: `FATAL Fatal error flag error: unable to parse flags:
  unable to parse flag: invalid argument "[CRITCAL]" for "--severity" flag`.
- `actionlint` is the offline proof of the input of the workflow: in a scratch copy, the reference
  `TRIVY_SEVERITY: ${{ inputs.trivy-severity }}` without the declaration gives
  `property "trivy-severity" is not defined in object type {check-targets: string; container: bool;
  ...} [expression]`, and the same reference exits 0 once the input is declared.
- The live check of this repository stays as it is: `ci.yml:231` calls the workflow with no
  `trivy-severity`, and its fixture passes the step today (`tests/test-k8s-validate-trivy.sh` gives
  `5 of 5 cases passed`; the case `trivy config ignores .kube-linter-exclude sidecar files` of
  `tests/test-k8s-validate.sh` runs the step with no `TRIVY_SEVERITY` and expects exit 0, so its
  render holds no HIGH or CRITICAL finding).
- The two-scan gate that the change mirrors already runs in this repository: `scripts/image-check.sh`
  runs the report scan at line 163 and the gate scan at line 174, and
  `openspec/specs/shared-workflow-image/spec.md` holds it as the requirement
  `Selectable gate severity`.

## Existing Tool Considered

Trivy (https://github.com/aquasecurity/trivy), Apache-2.0, in use in this step and in `image.yml`.
`--severity` selects the severities that fail, `--exit-code` sets the failure, and `--output`
silences the gate scan, so the change adds no tool and no parser of findings: it calls no `jq` and
reads no SARIF, JSON or table output. The alternatives check of #282 records the same verdict. The
change deletes no file and removes no internal code: it keeps the one `trivy config` invocation of
the default and adds a report scan and a gate scan for `CRITICAL`.
