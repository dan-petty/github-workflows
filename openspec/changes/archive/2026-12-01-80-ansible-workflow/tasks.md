# Tasks

## 1. The fixture

Kind: behavior.

- [x] 1.1 Add the fixture `tests/fixtures/ansible/` (collection, `pyproject.toml`, `uv.lock`, `Makefile`, `test.sh`) and run the commands of the job on it before the workflow exists
  - Verification: `$ cd tests/fixtures/ansible && uv sync --locked && PATH="$PWD/.venv/bin:$PATH" ./test.sh` exits 0, and `ansible-lint` in `collection` exits 0

## 2. The workflow and CI

Kind: other.

- [x] 2.1 Add `.github/workflows/ansible.yml`, and call it twice from `ci.yml` with the filter, the jobs and the gate
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Run the commands of the job on the fixture, on a checkout of dan-petty/infra and on a checkout of the second caller, and run a lint violation, a failed script and a stale lock
  - Verification: each command exits 0 on a project that passes, and non-zero on each failing case
- [x] 2.3 Decide whether a shellcheck step of a caller belongs to the workflow
  - Verification: `git ls-files '*.sh'` and the files of its shellcheck step are the same in the second caller, and shellcheck of `mise.lock` exits 0 on them

## 3. Documents

Kind: other.

- [x] 3.1 Describe the workflow in README.md and add the check commands
  - Verification: `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- Live check after the push: `Ansible / Ansible`, `Ansible targets / Ansible` and `CI gate` pass on the head of the pull request.
- dan-petty/infra and the second caller replace their jobs with the call after the release of this change.
