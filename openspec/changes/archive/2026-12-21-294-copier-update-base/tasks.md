# Tasks

## 1. Keep the files in the old render of copier update

Kind: behavior. Reads: `copier.yml`, `tests/test-repository-template.sh`. Changes: `copier.yml`,
`tests/test-repository-template.sh`.

- [x] 1.1 Add the cases `before: no conflict` and `before: each file of the template is the render
  of v1.1.0` to `tests/test-repository-template.sh`: tag a release v0.9.0 with no question
  `pre_commit_workflow` or `private_data_workflow`, render it, and update it to v1.1.0.
  - Verification: `$ tests/test-repository-template.sh` exits 1 with a `FAIL` line for each case
- [x] 1.2 In `_exclude` of `copier.yml`, write the conditions of `pre-commit.yml` and
  `private-data.yml` as `is false`, and say why in its comment.
  - Verification: `$ tests/test-repository-template.sh` exits 0 and its output holds no line that
    starts `FAIL`
  - Verification: `$ yamllint --strict copier.yml` exits 0
  - Verification: `$ shellcheck tests/test-repository-template.sh` exits 0
