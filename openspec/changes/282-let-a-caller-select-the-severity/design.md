# Design

## Context

Each step of `scripts/k8s-validate.sh` reads its input through an environment variable that the job
`Validate` of `.github/workflows/k8s-validate.yml` sets from a workflow input
(`KUSTOMIZE_ROOTS`, `TRIVY_IGNORE_FILE` and the others at lines 130 to 139 of the workflow). The
step `trivy` (`check_trivy`, `scripts/k8s-validate.sh:308`) runs one `trivy config` in the work
folder of the run with `--exit-code 1 --severity HIGH,CRITICAL`, and the step `Run trivy config`
runs `"$K8S_VALIDATE" trivy`.

`image.yml` gives its caller the input `gate-severity` for the same need, with a report scan that
exits 0 and a gate scan that exits 1 (`scripts/image-check.sh:154-176`, and the requirement
`Selectable gate severity` of `openspec/specs/shared-workflow-image/spec.md`). See `proposal.md`
for the motivation of this change.

## Goals / Non-Goals

**Goals:**

- A caller selects the severities that fail `trivy config` with the input `trivy-severity`:
  `HIGH,CRITICAL` (the default) or `CRITICAL`.
- The log holds each HIGH and CRITICAL finding of the render with either value.
- The default changes nothing a caller sees: one `trivy config` command, its arguments, its exit
  code and its output stay as they are.

**Non-Goals:**

- Severities outside HIGH and CRITICAL, such as MEDIUM or LOW, and a selectable severity for the
  other steps (`kubeconform`, `kube-linter`) or for the OpenTofu scan of `opentofu.yml`, which
  keeps its own `--severity HIGH,CRITICAL`.
- An ignore-file change, a SARIF file or a code-scanning upload for the k8s step.
- A new caller job in `.github/workflows/ci.yml` for the new input.
- `.github/labels.yml`: intake gave this item the scope `k8s`, and the file declares no
  `scope/k8s` label. No acceptance criterion of #282 needs a label, and a label is repository
  metadata rather than behavior of the workflow, so this change leaves the file as it is.
- The template of `templates/repository/`: it renders no caller of `k8s-validate.yml`.

## Decisions

1. **Name the input `trivy-severity` and the variable `TRIVY_SEVERITY`, and put the assignment in
   the `env` block of the job `Validate` beside `TRIVY_IGNORE_FILE`.** The value reaches the script
   through `env`, so no input of a caller lands in a shell script, as in `image.yml`. The workflow
   already names its trivy input with the `trivy` prefix (`trivy-ignorefile`,
   `.github/workflows/k8s-validate.yml:80`), and a caller that passes an input to both workflows
   writes the two names side by side.
   - Rejected: reuse the name `gate-severity` of `image.yml`. The two workflows have different
     value sets and different scopes, and one job of a caller can call both, so one name would read
     as one behavior for two settings.
   - Rejected: a boolean input such as `trivy-critical-only`. It cannot express a severity list,
     and the spec of `image.yml` already fixes the value set `HIGH,CRITICAL` or `CRITICAL`.
2. **Keep one scan for the default and run two scans for `CRITICAL`.** For the default the step
   runs `trivy config --exit-code 1 --severity HIGH,CRITICAL`, the command of today. For `CRITICAL`
   it runs the report scan `trivy config --exit-code 0 --severity HIGH,CRITICAL`, whose findings
   reach the log, and then the gate scan
   `trivy config --exit-code 1 --severity CRITICAL --format table --output /dev/null`, whose exit
   code decides the step. Evidence: with `--severity CRITICAL --exit-code 1` alone, Trivy 0.77.0
   prints no finding of the render, so a HIGH finding would leave no line in the log (probe in the
   proposal). `--output /dev/null` keeps the CRITICAL finding to one line of the report scan, as
   `scripts/image-check.sh:174-175` does for the gate scan of `image.yml`.
   - Rejected: one scan with `--severity` of the input and `--exit-code 1`. It drops the HIGH
     findings from the log, and criterion 2 of #282 requires them there.
   - Rejected: two scans for each value, report then gate, as `image.yml` does for each gate
     target. It adds a scan of each render to every existing caller and changes no result, so the
     default path stays one command.
   - Rejected: one scan with `--format json`, and `jq` to count the findings of the severities that
     the caller selects. It builds and keeps a parser of the output schema of trivy, and the flags
     `--severity` and `--exit-code` already give the selection.
3. **Refuse a value other than `HIGH,CRITICAL` or `CRITICAL` in the script, before the first scan,
   with a message that names the value.** Trivy accepts its own severities, so
   `--severity MEDIUM,HIGH,CRITICAL` would fail the step on a finding that the report scan does not
   print; and trivy's own message for a bad value names the flag rather than the input (probes in
   the proposal). `scripts/image-check.sh:185-188` refuses the values outside its set in the same
   way. The check sits in `check_trivy`, so the step `trivy` and the step `all` share it.
   - Rejected: let trivy parse the value. A valid severity list outside the two would leave the log
     and the gate out of agreement, and the error of trivy does not name `trivy-severity`.
4. **Test with the real trivy on two renders that the test writes.** `tests/test-k8s-validate-trivy.sh`
   already writes its render, so it gains a second folder: a `Deployment` with the image
   `example.com/app:latest`, whose findings are HIGH only (KSV-0014 and KSV-0118), beside the
   existing `ClusterRole` with the CRITICAL finding KSV-0041. The default, the `CRITICAL` cases, the
   log lines and the refused values are all observable there with trivy, no network and no stub.
   - Rejected: a stub `trivy` on `PATH` that records its arguments, as the fake `docker` of
     `tests/test-image-check.sh` does. It proves the arguments only, while criteria 2 and 3 of #282
     are the exit code and the log of the real trivy. The default is observable without it: the same
     render fails with `TRIVY_SEVERITY` unset and passes with `CRITICAL`.
5. **Prove the workflow input with `actionlint` and with the live check of the step.** `actionlint`
   refuses a reference to an input that the workflow does not declare (probe in the proposal), so
   the scenario of the input names it, with `shellcheck`, `zizmor` and `yamllint` for the changed
   files. The default call of `ci.yml` keeps the step `Run trivy config` of `K8s run / Validate`
   green, and the spec names that live check.
   - Rejected: a repository test that reads the input of the workflow file with `yq`, as
     `tests/test-container-input.sh` does. A scenario of a workflow names a validator command or a
     live check as its proof; such a test would also add a job to `ci.yml` for a value that
     `actionlint` already refuses when it is wrong.

## Risks / Trade-offs

- A caller that sets `trivy-severity: CRITICAL` gets two `trivy config` scans of each render, and
  the step `Run trivy config` has a limit of 5 minutes → the default keeps one scan, so only a
  caller that asks for `CRITICAL` pays the second scan, and trivy config reads local files and the
  checks of its binary, with no database download.
- A log of a `CRITICAL` caller holds the findings of the report scan only, because the gate scan
  writes its report to `/dev/null` → the report scan covers HIGH and CRITICAL, so no finding of
  the render is lost, and a CRITICAL finding keeps one line.
- `TRIVY_SEVERITY` is an environment variable of the step, so a local run of the script can set a
  value that the workflow cannot pass → the check in the script is the one contract for both, and
  the spec names the two accepted values.

## Open Questions

- Whether a caller needs the log to hold MEDIUM or LOW findings. The report scan is HIGH and
  CRITICAL, so a wider report is a later change of the same requirement and needs no change to the
  input.
