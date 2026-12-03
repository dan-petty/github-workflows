# Tasks

## 1. Pass the rendered template Renovate config to the extra validator run

Kind: other. Reads: `.github/workflows/ci.yml`, `.github/workflows/lint.yml`, `templates/repository/.github/renovate.json`, `tests/fixtures/renovate/extra.json`, `openspec/specs/shared-workflow-lint/spec.md`. Changes: `.github/workflows/ci.yml`.

- [ ] 1.1 In `.github/workflows/ci.yml`, change the value of `renovate-config-files` of the job `workflows` from the one line `tests/fixtures/renovate/extra.json` to a block under `renovate-config-files: |` with two lines, `tests/fixtures/renovate/extra.json` and `templates/repository/.github/renovate.json`. The step `Validate the extra Renovate config files` of `.github/workflows/lint.yml` then validates the config that the template renders as a repository config. Keep the fixture line, because the scenario `A valid extra file` of `openspec/specs/shared-workflow-lint/spec.md` names it. Change no step of `.github/workflows/lint.yml`. The second verification proves only that the one-line form is gone, so the block value must hold both paths
  - Verification: `$ uv run devops ci --check --only actionlint,zizmor` passes
  - Verification: `$ ! git grep -n -F 'renovate-config-files: tests/fixtures/renovate/extra.json' -- .github/workflows/ci.yml` passes
