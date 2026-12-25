# Tasks

## 1. Name the writer of each credential

Kind: code. Changes: `.github/workflows/release.yml`, `.github/workflows/ci.yml`, `tests/test-release-credentials.sh`, `README.md`.

- [x] 1.1 Write the test of the message for the 4 cases, and run it in `ci.yml`
  - Verification: `$ tests/test-release-credentials.sh`
- [x] 1.2 Change the message and the section of `README.md`
  - Verification: `$ ! git grep -n -e '--only 5,6' -- . ':!openspec/changes'`
- [x] 1.3 Run the lint of the workflows, the scripts and the YAML files
  - Verification: `$ actionlint && zizmor --offline .github/ && shellcheck tests/test-release-credentials.sh`
