# Tasks

## 1. Test the release-please files

Kind: behavior. Reads: `tests/test-repository-template.sh`, `templates/repository/release-please-config.json.jinja`, `templates/repository/.release-please-manifest.json`. Changes: `tests/test-repository-template.sh`.

- [x] 1.1 Add the cases of `check-jsonschema` to `tests/test-repository-template.sh`: the config and the manifest of each release type, and the negative case with `"release-type": 5`
  - Verification: `$ tests/test-repository-template.sh | grep -c '^ok .*check-jsonschema'` prints 7

## 2. Name the checks

Kind: documents. Reads: `.github/workflows/ci.yml`, `templates/README.md`. Changes: `.github/workflows/ci.yml`, `templates/README.md`, `tests/test-repository-template.sh`.

- [x] 2.1 Name the checks in the header comment of the test, the step comment of `.github/workflows/ci.yml` and the section "Test" of `templates/README.md`
  - Verification: `$ actionlint .github/workflows/ci.yml` passes
  - Verification: `$ yamllint --strict -c .yamllint.yaml .github/workflows/ci.yml` passes
  - Verification: `$ grep -c check-jsonschema tests/test-repository-template.sh .github/workflows/ci.yml templates/README.md` prints a count of 1 or more for each file
