# Proposal: Check the rules of rendered rule ConfigMaps and PrometheusRule objects

## Why

Issue #183. The step `promtool` of `k8s-validate.yml` checks only the files of the input `promtool-rules`, and the
default of that input is empty. A rule file that a caller does not list gets no check. The rules inside a rendered
ConfigMap with the label `prometheus-rule: "true"` get no check. The rules inside a rendered `PrometheusRule`
object get no check. A new rule file needs a new entry in each caller, and a caller can forget it.

## What Changes

- `check_promtool` of `scripts/k8s-validate.sh` also reads the folder `RENDERED`. For each rendered ConfigMap with
  the label `prometheus-rule: "true"`, it gives each data value with a `.yml` or `.yaml` key to
  `promtool check rules` on standard input. For each rendered `PrometheusRule`, it gives `.spec` the same way.
- The step prints the name of the file (and the data key) before each check, so a finding names one object.
- The input `promtool-rules` stays for plain rule files. It gets no new input.
- `tests/test-k8s-validate.sh` gets the cases of the new checks.
- The texts of `README.md`, `.github/workflows/k8s-validate.yml` and the script header say that the step checks
  the rendered objects.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: 3 new requirements for the step `promtool`.

## Impact

- Code: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`
- Documents: `README.md`, `.github/workflows/k8s-validate.yml` (comments and input description)
- A caller with a malformed rule in a rendered object now fails the step `Check the Prometheus rules`.

## Feasibility

- `promtool check rules` reads standard input when it gets no file. With promtool 3.17.0, `printf '<rule group>' | promtool check rules` prints `Checking standard input` and exits 0 for a valid rule and 1 for `sum(` with an unclosed parenthesis.
- `yq --version` gives v4.54.3, the version of the devtools image. `yq '.data[strenv(key)]'` gives one data value, and `yq '.spec'` gives the rule groups of a `PrometheusRule`.
- Before the change, `tests/test-k8s-validate.sh` with a malformed rule in a labelled ConfigMap and in a `PrometheusRule` exits 0 for the step. The new cases fail on `main`.

## Existing Tool Considered

`promtool` and `yq` of the devtools image cover the check. The change builds no linter and adds no tool and no
input. The code is one shell function of about 20 lines that selects the objects and calls `promtool`. The change
deletes no internal code.
