# Tasks

## 1. Add the script

Kind: behavior.

- [x] 1.1 `tests/test-rerun-transient.sh` holds one case for each cause and for each run that the script leaves
  - Verification: `$ tests/test-rerun-transient.sh`
- [x] 1.2 `scripts/rerun-transient.sh` passes the test
  - Verification: `$ tests/test-rerun-transient.sh && shellcheck scripts/rerun-transient.sh`

## 2. Add the workflows

Kind: workflows.

- [x] 2.1 `rerun-transient.yml` and `rerun-transient-caller.yml` call the script, and `ci.yml` runs its test
  - Verification: `$ actionlint && zizmor --offline .github/ && yamllint --strict .github`

## 3. Add them to the documents

Kind: documents.

- [x] 3.1 `README.md` lists the workflow and has the section `### rerun-transient.yml`
  - Verification: `$ grep -n '^### .*rerun-transient\.yml' README.md`

## 4. Pending after the merge

- Pending an agent: read the first runs of `Rerun transient` in this repository, then add the caller to the other repositories.
