# Tasks

## 1. Check the rules of rendered objects

Kind: behavior. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`. Changes: the same files.

- [x] 1.1 `tests/test-k8s-validate.sh` fails when a malformed rule in a labelled ConfigMap or in a `PrometheusRule` does not stop the step, when a valid rule does not pass, or when a ConfigMap without the label stops the step.
  - Verification: `$ tests/test-k8s-validate.sh`
- [x] 1.2 `check_promtool` gives each rule text of a rendered rule ConfigMap and of a rendered `PrometheusRule` to `promtool check rules` on standard input, and keeps the files of `PROMTOOL_RULES`.
  - Verification: `$ tests/test-k8s-validate.sh`

## 2. Update the texts

Kind: documents. Reads: `README.md`, `.github/workflows/k8s-validate.yml`. Changes: the same files and the headers of the script and of the test.

- [x] 2.1 The row `promtool-rules` of `README.md`, the input description and the header comment of `k8s-validate.yml`, the step list of `scripts/k8s-validate.sh` and the case list of `tests/test-k8s-validate.sh` say that the step also checks the rendered rule ConfigMaps and `PrometheusRule` objects.
  - Verification: `$ git grep -c 'PrometheusRule' -- README.md .github/workflows/k8s-validate.yml scripts/k8s-validate.sh tests/test-k8s-validate.sh`
