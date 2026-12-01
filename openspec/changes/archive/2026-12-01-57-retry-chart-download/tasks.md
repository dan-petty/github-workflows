# Tasks

## 1. Chart downloads

Kind: behavior.

- [x] 1.1 Add the cases of a failed chart download to `tests/test-k8s-validate.sh`, which fail with one attempt
  - Verification: `$ mise exec -- tests/test-k8s-validate.sh`
- [x] 1.2 Run `helm repo add` and `helm dependency build` up to three times in the render step of `scripts/k8s-validate.sh`
  - Verification: `$ mise exec -- tests/test-k8s-validate.sh`

## 2. Documents

Kind: other.

- [x] 2.1 State the attempts in `README.md`, "k8s-validate.yml"
  - Verification: `$ grep -n "618 jwt:expired" README.md`
