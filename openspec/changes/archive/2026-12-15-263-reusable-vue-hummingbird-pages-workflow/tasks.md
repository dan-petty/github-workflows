# Tasks

## 1. Reusable workflow test and implementation (workflows)

- [x] 1.1 Add `tests/test-pages.sh` asserting trigger, permissions, inputs, container image pin, action SHA pins, step order, env-only input handling, and `actionlint` compliance.
  Verification: `$ tests/test-pages.sh`
- [x] 1.2 Add `.github/workflows/pages.yml`, wire `tests/test-pages.sh` into `.github/workflows/ci.yml`, and document `pages.yml` in `README.md`.
  Verification: `$ tests/test-pages.sh && actionlint && zizmor --offline .github/ && git ls-files -z '*.sh' | xargs -0 -r shellcheck && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict && scripts/private-data-scan.sh dir .`
