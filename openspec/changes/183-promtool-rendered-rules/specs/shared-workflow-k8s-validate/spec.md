## ADDED Requirements

### Requirement: The step promtool checks the rules of a rendered rule ConfigMap
The step `promtool` of `scripts/k8s-validate.sh` SHALL give each data value with a `.yml` or `.yaml` key of each rendered ConfigMap that has the label `prometheus-rule: "true"` to `promtool check rules` on standard input. It SHALL print the file name before each check.

#### Scenario: A malformed rule in a rendered rule ConfigMap stops the step
- **WHEN** `tests/test-k8s-validate.sh` writes a ConfigMap with the label `prometheus-rule: "true"` and a malformed rule into the render folder and runs `env -u PROMTOOL_RULES RENDERED=<folder> scripts/k8s-validate.sh promtool`
- **THEN** the command exits non-zero and its output names the file, and it exits 0 when the same ConfigMap holds a valid rule

### Requirement: The step promtool checks the rules of a rendered PrometheusRule
The step `promtool` of `scripts/k8s-validate.sh` SHALL give the `.spec` of each rendered `PrometheusRule` object to `promtool check rules` on standard input. It SHALL print the file name before each check.

#### Scenario: A malformed rule in a rendered PrometheusRule stops the step
- **WHEN** `tests/test-k8s-validate.sh` writes a `PrometheusRule` with a malformed rule into the render folder and runs `env -u PROMTOOL_RULES RENDERED=<folder> scripts/k8s-validate.sh promtool`
- **THEN** the command exits non-zero and its output names the file, and it exits 0 when the object holds a valid rule

### Requirement: The step promtool ignores a ConfigMap without the rule label
The step `promtool` of `scripts/k8s-validate.sh` SHALL check no data value of a rendered ConfigMap that lacks the label `prometheus-rule: "true"`. It SHALL exit 0 when the folder of rendered objects holds no rule object and the input `promtool-rules` is empty.

#### Scenario: A ConfigMap without the label passes the step
- **WHEN** `tests/test-k8s-validate.sh` runs the step on a ConfigMap with no such label whose data holds a malformed rule, and on an empty render folder
- **THEN** both commands exit 0
