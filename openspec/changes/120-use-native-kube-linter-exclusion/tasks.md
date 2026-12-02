# Tasks

## 1. Exclude checks with the option of kube-linter

Kind: other. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`, `.github/workflows/k8s-validate.yml`. Changes: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`, `.github/workflows/k8s-validate.yml`, `README.md`.

- [x] 1.1 Replace the ignore-file cases of `tests/test-k8s-validate.sh` with the exclusion cases, then replace the ignore-file loop of `check_kube_linter` with `--exclude`, and the input `kube-linter-ignorefile` with `kube-linter-exclude` in the workflow and the README. Run `tests/test-k8s-validate.sh` in the devtools image.
  - Verification: `$ ! git grep -n -I -F -e KUBE_LINTER_IGNORE_FILE -e kube-linter-ignorefile -- scripts .github README.md tests`

## 2. Delete the egress check

Kind: other. Reads: `.kube-linter.yaml`, `tests/test-kube-linter-config.sh`. Changes: `.kube-linter.yaml`, `tests/test-kube-linter-config.sh`, `README.md`.

- [x] 2.1 Delete `network-policy-egress-alone` from `.kube-linter.yaml`, its cases from `tests/test-kube-linter-config.sh` and its line from `README.md`. Run `tests/test-kube-linter-config.sh`; it prints `4 of 4 cases passed`.
  - Verification: `$ ! git grep -n -I -F network-policy-egress-alone -- . ':!openspec'`

## Criteria

- Group 1: A check named in `kube-linter-exclude` passes, and a check not named still fails.
- Group 2: The shared config holds no CEL check, and the test of the config passes.
- Pending person: A release holds the change, and dan-petty/infra moves to `kube-linter-exclude`; no test of this repository can assert either step.
