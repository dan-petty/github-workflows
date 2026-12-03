# Tasks

## 1. Check each downloaded chart against its index digest

Kind: behavior. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`. Changes: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`.

- [x] 1.1 Add the failing cases to `tests/test-k8s-validate.sh`: the line `OK` of the archive in the case `the render makes a failed chart download again` and of the second archive of the case `a locked chart with two HTTP repositories renders`, the case `a chart with other bytes than the digest of its index stops the render` on a repository whose archive the test packages again after its index, and the case `a chart whose index entry has no digest renders` with its note
  - Verification: `$ ! tests/test-k8s-validate.sh` on the base script
- [x] 1.2 Add the function `check_digests` to `scripts/k8s-validate.sh`, and run it in the render step after `dependency_build`
  - Verification: `$ tests/test-k8s-validate.sh && shellcheck scripts/k8s-validate.sh tests/test-k8s-validate.sh`

## 2. State the check in the README

Kind: other. Changes: `README.md`.

- [x] 2.1 State the digest check in `README.md`, "k8s-validate.yml"
  - Verification: `$ pre-commit run --files README.md`
