# Tasks

## 1. Renovate configuration

Kind: other.

- [x] 1.1 Remove `!.github/workflows/ci.yml` and `additionalBranchPrefix: "released-"` from `.github/renovate.json`, and apply `commitMessagePrefix: "fix(deps):"` to `.github/workflows/**` (`github-actions`), `templates/**`, and `.pre-commit-config.yaml`
  - Verification: `$ renovate-config-validator --strict --no-global .github/renovate.json` exits 0

## 2. Documents and specifications

Kind: other.

- [x] 2.1 Update the Releases section in `README.md` and the `template-source` requirement in `openspec/specs/template-source/spec.md`
  - Verification: `$ openspec validate --specs --strict` and `$ bash tests/test-repository-template.sh` exit 0
