# Tasks

## 1. Add the scripts

Kind: behavior.

- [x] 1.1 `tests/test-trivy-db.sh` holds the cases of `need`, `download` and `prune`, and `tests/test-image-check.sh` holds a valid, an old and a missing copy, each with and with no registry
  - Verification: `$ tests/test-trivy-db.sh && tests/test-image-check.sh`
- [x] 1.2 `scripts/trivy-db.sh` and `scripts/image-check.sh` pass the tests
  - Verification: `$ tests/test-trivy-db.sh && tests/test-image-check.sh && shellcheck scripts/trivy-db.sh scripts/image-check.sh`

## 2. Add the workflows

Kind: workflows.

- [x] 2.1 `trivy-db.yml` calls the script, `image.yml` restores the copies, `image-caller.yml` calls both, and `ci.yml` runs the test
  - Verification: `$ actionlint && zizmor --offline .github/ && yamllint --strict .github`

## 3. Add them to the documents

Kind: documents.

- [x] 3.1 `README.md` lists the workflow and has the section `### trivy-db.yml`
  - Verification: `$ grep -n '^### .*trivy-db\.yml' README.md`

## 4. Pending after the merge

- Pending an agent: add the caller to devops-cli after the release, then count the downloads of its image jobs for one day.
