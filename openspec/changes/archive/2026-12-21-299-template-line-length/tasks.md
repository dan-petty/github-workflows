# Tasks

## 1. Keep each caller under the line limit

Kind: behavior. Reads: `templates/repository/.github/workflows/`. Changes: the templates of
`labels.yml`, `pr-title.yml` and `release.yml`, `tests/test-repository-template.sh`.

- [x] 1.1 Add the case `longtag` to `tests/test-repository-template.sh`: render with
  `template_ref=v100.100.100` and validate the render.
  - Verification: `$ tests/test-repository-template.sh` exits 1 with `FAIL longtag: yamllint --strict`
- [x] 1.2 Add the disable comment above each `uses:` line of the three templates.
  - Verification: `$ tests/test-repository-template.sh` exits 0
  - Verification: `$ shellcheck tests/test-repository-template.sh` exits 0
