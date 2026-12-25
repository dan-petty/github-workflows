# Tasks

## 1. The workflow (behavior)

- [x] 1.1 Write `tests/test-generated-files.sh`: the permissions, the inputs, the trust limit, and the scripts of the steps in a scratch repository
  - Verification: `$ tests/test-generated-files.sh`
- [x] 1.2 Write `.github/workflows/generated-files.yml`, and add it to `tests/test-container-input.sh`
  - Verification: `$ tests/test-generated-files.sh && tests/test-container-input.sh && actionlint && zizmor --offline .github/ && yamllint --strict .github/workflows/generated-files.yml`

## 2. CI and the document (workflows)

- [x] 2.1 Run the test in the job Changes output of `.github/workflows/ci.yml`
  - Verification: `$ grep -c 'tests/test-generated-files.sh' .github/workflows/ci.yml` prints 1
- [x] 2.2 Describe the workflow, its inputs, its secret and its trust limit in `README.md`
  - Verification: `$ grep -c '^### .generated-files.yml.$' README.md` prints 1
