# Tasks

## 1. Accept a push to the default branch

Kind: behavior.

- [x] 1.1 `tests/test-rerun-transient.sh` holds the cases of a push: a temporary cause, `--dry-run`, another branch, a newer commit, a second attempt, a fault of the change, the wait for a registry and a newer commit during the wait
  - Verification: `$ tests/test-rerun-transient.sh`
- [x] 1.2 `scripts/rerun-transient.sh` passes the test
  - Verification: `$ tests/test-rerun-transient.sh && shellcheck scripts/rerun-transient.sh`

## 2. Take the runs of a push in this repository

Kind: workflows.

- [x] 2.1 The condition of `rerun-transient-caller.yml` accepts a push to the default branch
  - Verification: `$ actionlint && zizmor --offline .github/ && yamllint --strict .github`

## 3. Describe it

Kind: documents.

- [x] 3.1 `README.md` names the runs that the job leaves and the condition for a push
  - Verification: `$ grep -n 'default_branch' README.md`

## 4. Pending after the merge

- Pending an agent: read the first run of `Rerun transient` for a failed push of this repository.
