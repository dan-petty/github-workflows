## ADDED Requirements

### Requirement: The step kube-linter turns off the checks that the caller names
The workflow `k8s-validate.yml` MUST give each line of the input `kube-linter-exclude` to `kube-linter lint` as `--exclude`, and MUST turn off no other check. An empty input MUST turn off no check. The workflow MUST NOT take an ignore file for kube-linter.

#### Scenario: A named check passes
- **WHEN** The command `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case lints a workload with no liveness probe with `no-liveness-probe` excluded
- **THEN** The case prints `ok   kube-linter: an excluded no-liveness-probe passes`

#### Scenario: A check that the caller does not name still fails
- **WHEN** The command `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case lints the same workload with `no-readiness-probe` excluded
- **THEN** The case prints `ok   kube-linter: a check that is not excluded still fails`
