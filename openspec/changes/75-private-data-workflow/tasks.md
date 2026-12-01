# Tasks

## 1. The config of a caller

Kind: behavior.

- [x] 1.1 Add the cases of a config of a caller to `tests/test-private-data-scan.sh`: its rule and allowlist, the shared and default rules, the rule `private-domain`, the folder `.workflow-source`, a config that does not extend the shared rules and a missing config
  - Verification: `$ mise exec -- tests/test-private-data-scan.sh` fails these cases before 1.2
- [x] 1.2 Read `GITLEAKS_CONFIG` in `scripts/private-data-scan.sh`, fail a config without the rule `private-ipv4`, and skip `.workflow-source` in `.gitleaks.toml`
  - Verification: `$ mise exec -- tests/test-private-data-scan.sh`

## 2. The workflow, CI and the hook

Kind: other.

- [x] 2.1 Add `.github/workflows/private-data.yml`, call it from the job `private-data` of `ci.yml`, run the test of the rules in the job `private-data-rules`, and add the workflow to `.github/actionlint.yaml`
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Run the commands of the steps of the job on a checkout of this repository and of dan-petty/infra, with this commit in `.workflow-source`, also with a config of infra that adds its four path allowlists
  - Verification: each step command exits 0, and a private address that the check adds to the checkout makes the scan exit 1
- [x] 2.3 Add the hook `private-data-guard` to `.pre-commit-hooks.yaml`
  - Verification: `.venv/bin/pre-commit validate-manifest .pre-commit-hooks.yaml` exits 0, and `pre-commit try-repo` of the hook fails a staged private address
- [x] 2.4 Release an update of gitleaks as `fix(deps)` in `.github/renovate.json`
  - Verification: `.venv/bin/yamllint --strict .` exits 0 and the config validator of Renovate accepts the file

## 3. Documents

Kind: other.

- [x] 3.1 Describe in README.md the workflow, its input and secret, the config of a caller, the hook and the check commands
  - Verification: `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- Live check after the push: `Private-data guard / Scan`, `Private-data rules` and `CI gate` pass on the head of the pull request, and the log of the job `Scan` shows the number of private domains or the warning.
- dan-petty/infra replaces its copy with the workflow and the hook after the release of this change.
