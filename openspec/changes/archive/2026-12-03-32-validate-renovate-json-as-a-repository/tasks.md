# Tasks

## 1. Pass the rendered template Renovate config to the extra validator run

Kind: other. Reads: `.github/workflows/ci.yml`, `.github/workflows/lint.yml`, `templates/repository/.github/renovate.json`, `tests/fixtures/renovate/extra.json`, `openspec/specs/shared-workflow-lint/spec.md`. Changes: `.github/workflows/ci.yml`.

- [x] 1.1 In `.github/workflows/ci.yml`, change the value of `renovate-config-files` of the job `workflows` from the one line `tests/fixtures/renovate/extra.json` to a block under `renovate-config-files: |` with two lines, `tests/fixtures/renovate/extra.json` and `templates/repository/.github/renovate.json`. The step `Validate the extra Renovate config files` of `.github/workflows/lint.yml` then validates the config that the template renders as a repository config. Keep the fixture line, because the scenario `A valid extra file` of `openspec/specs/shared-workflow-lint/spec.md` names it. Change no step of `.github/workflows/lint.yml`. The second verification proves only that the one-line form is gone, so the block value must hold both paths
  - Verification: `$ uv run devops ci --check --only actionlint` passes
  - Verification: `$ ! git grep -n -F 'renovate-config-files: tests/fixtures/renovate/extra.json' -- .github/workflows/ci.yml` passes

## Amendments

- Group 1, command: The first verification command of task 1.1 runs the row `zizmor` of `devops ci`, and the runner pod image holds no `zizmor` program, so the command cannot exit 0 in the pod. The plan premise that names `zizmor` an image tool of the runner capability list does not hold in this pod.. Evidence: `uv run devops ci --check --only actionlint,zizmor` exits 1 with `zizmor could not run (exit 127): Executable 'zizmor' not found in PATH`. `command -v zizmor` exits 127 with no output, and a search of the whole pod for `*zizmor*` lists only `/app/.venv/lib/python3.14/site-packages/devops_cli/security/zizmor.py`, its `.pyc`, and `.github/zizmor.yml`. The same command exits 127 on the stashed, pristine tree, so the change is not the cause. The pod has no network, no `docker` or `podman`, and no pre-commit cache, so no real `zizmor` can be provided. `uv run devops ci --check --only actionlint` exits 0, and `actionlint .github/workflows/ci.yml` exits 0 with no output, which is the WHEN line of the scenario `The call accepts the template config path`.. `uv run devops ci --check --only actionlint,zizmor` -> `uv run devops ci --check --only actionlint`
