# Tasks

## 1. Allowlist public defaults in the shared guard

Kind: behavior. Changes: `tests/test-private-data-scan.sh`, `.gitleaks.toml`.

- [x] 1.1 In `tests/test-private-data-scan.sh`, add passing cases for `169.254.169.254/32`, `169.254.169.254`, `10.88.0.0/16`, `10.244.0.0/16` and `/dev/fuse`, plus negative control cases for a host inside each subnet, another link-local address, and a device name with a trailing suffix.
  - Verification: `$ tests/test-private-data-scan.sh` fails on the 5 new positive cases before 1.2
- [x] 1.2 In `.gitleaks.toml`, add the allowlist entries to `private-ipv4`, `link-local-ipv4` and `device-path`.
  - Verification: `$ tests/test-private-data-scan.sh` exits 0
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0

## 2. Add `gitleaks_config` and `pre_commit_workflow` template answers

Kind: behavior. Changes: `tests/test-repository-template.sh`, `copier.yml`, `templates/repository/.github/workflows/private-data.yml.jinja`, `templates/repository/{{_copier_conf.answers_file}}.jinja`.

- [x] 2.1 In `tests/test-repository-template.sh`, add cases for default renders (omitted keys), `gitleaks_config=.gitleaks.toml`, refused `gitleaks_config` values (both copy and stored recopy), `pre_commit_workflow=false`, and `copier update` preservation.
  - Verification: `$ tests/test-repository-template.sh` fails on the new cases before 2.2
- [x] 2.2 Update `copier.yml`, `templates/repository/.github/workflows/private-data.yml.jinja` and `templates/repository/{{_copier_conf.answers_file}}.jinja` to implement both answers and validation.
  - Verification: `$ tests/test-repository-template.sh` exits 0

## 3. Document the allowlists and answers and run linters

Kind: documents. Changes: `README.md`, `templates/README.md`.

- [x] 3.1 Update `README.md` ("Private-data guard") and `templates/README.md` (questions and files tables).
  - Verification: `$ actionlint && git ls-files -z '*.sh' | xargs -0 -r shellcheck && zizmor --offline .github/ && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict` exits 0
  - Verification: `$ openspec validate --all --strict` exits 0
