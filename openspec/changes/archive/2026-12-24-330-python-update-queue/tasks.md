# Tasks

## 1. Leave a held branch alone when main moves

Kind: behavior. Changes: `tests/test-renovate-presets.sh`, `renovate/base.json`.

- [x] 1.1 A case fails when a rule with `status-success` sets no `rebaseWhen` that keeps the branch
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.2 A case fails when such a rule leaves an open pull request behind `main`
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.3 The rule for `pep621` sets `rebaseWhen` to `conflicted` and `keepUpdatedLabel` to `scope/deps`
  - Verification: `$ tests/test-renovate-presets.sh`
  - Verification: `$ renovate-config-validator --strict renovate/base.json`

## 2. Document the setting

Kind: documents. Changes: `renovate/README.md`.

- [x] 2.1 `renovate/README.md` names both settings for held Python updates and their reason
  - Verification: `$ grep -nE 'conflicted|keepUpdatedLabel' renovate/README.md`

## Workflow follow-up

- After the merge, Renovate opens the first pull requests of the green updates of dan-petty/devops-cli within two of its runs, two in each run.
- The two red updates of dan-petty/devops-cli need a change there, with this change or without it. `pydantic-ai` 2.84.0 locks only together with `pydantic-ai-harness` 1.0.0, and Renovate puts that major version on a branch of its own, unless the rule of the group sets `separateMajorMinor` to `false`. `fastmcp` 4.2.11 locks only with `pydantic-ai` 2.84.0, so its branch needs one deletion after that update merges. `uv lock` accepted the three together on 2026-12-24. No test of dan-petty/devops-cli ran with them.
- The texts of dan-petty/devops-cli and dan-petty/infra that "Impact" names are corrected in their repositories.
