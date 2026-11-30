# Tasks

## 1. One gate job reports the check jobs

Kind: other.

- [x] 1.1 Add the job `gate` (name `CI gate`) to `.github/workflows/ci.yml`, with re-actors/alls-green at the commit of `v1.3.0`, and replace the Bash `case` of the job `k8s` with the same action
  - Verification: `$ mise exec -- actionlint` exits 0
  - Verification: `$ mise exec -- zizmor --offline .github/` exits 0
  - Verification: on a pull request into `main`, one commit that makes one job fail gives `CI gate` the conclusion `failure`; revert the commit
  - Verification: on a pull request into `main`, one commit that makes the condition of the job `changes` false gives `CI gate` the conclusion `success`, and the job `changes` and each path-filtered job are `skipped`; revert the commit

## 2. The test of the Bash code goes away

Kind: other.

- [x] 2.1 Delete `tests/test-ci-check-names.sh`, its step and path filter in `ci.yml`, and the install of `yq` in the job `actions`
  - Verification: `$ mise exec -- actionlint` exits 0

## 3. Settings baseline and documents

Kind: other.

- [x] 3.1 Set the required checks of the ruleset `main` of `github/repository.yaml` to `PR title / Semantic PR title` and `CI gate`
  - Verification: `$ .venv/bin/check-jsonschema --schemafile templates/github-repository.schema.json github/repository.yaml` exits 0
- [x] 3.2 Describe the gate in `README.md`, "Checks" and `k8s-validate.yml`, and correct the layout table
  - Verification: `$ .venv/bin/yamllint --strict .` and `$ mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- Pending a person: after the merge, give each open pull request a new head commit, then set the required checks of ruleset 28268030 to `CI gate` and `PR title / Semantic PR title`.
