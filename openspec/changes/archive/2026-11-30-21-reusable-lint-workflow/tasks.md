# Tasks

## 1. The zizmor pin

Kind: other.

- [x] 1.1 Move zizmor 1.33.1 from `pyproject.toml` and `uv.lock` to `mise.toml` and `mise.lock` (`mise lock --platform linux-x64,linux-arm64`, `uv lock`), and install it with mise in the job `YAML` of `ci.yml`
  - Verification: `mise install --locked`, `uv sync --frozen` and `mise exec -- zizmor --offline .github/workflows/` exit 0

## 2. The workflow

Kind: other.

- [x] 2.1 Add `.github/workflows/lint.yml` and the ignore entry of `.github/actionlint.yaml` for `job.workflow_repository` and `job.workflow_sha`
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Call it from `ci.yml` with the job `workflows` and the grant `contents: read`
  - Verification: `mise exec -- actionlint` and `mise exec -- tests/test-ci-check-names.sh` exit 0

## 3. Documents

Kind: other.

- [x] 3.1 Describe `lint.yml`, the grant of the caller, the check `Workflows / Lint` and the command `mise exec -- zizmor` in README.md and in the comments of `mise.toml` and `ci.yml`
  - Verification: read the sections; `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## 4. Live checks on the pull request

Kind: other.

- [x] 4.1 See the check `Workflows / Lint` pass on the head of the pull request
  - Verification: the check runs of the head commit (`uv run devops gh api repos/dan-petty/github-workflows/commits/<sha>/check-runs`)
- [x] 4.2 See a commit with a shellcheck finding fail `Workflows / Lint`, then remove the commit
  - Verification: the same check runs for that commit
- [x] 4.3 See a commit that removes the grant of the job `workflows` end the run with `startup_failure`, then remove the commit
  - Verification: `uv run devops gh api repos/dan-petty/github-workflows/actions/runs?head_sha=<sha>`

## Workflow follow-up

- The jobs `actionlint` and `shellcheck` and the zizmor step of the job `YAML` stay, because the live ruleset requires `actionlint` and `shellcheck`. A later item deletes them after #8 gives CI one gate check and a person changes the ruleset.
- The calls in the other repositories are items of those repositories, after the first release that holds `lint.yml`.
- Pending a person: a run of `lint.yml` on the self-hosted runner of dan-petty/homelab, which needs a caller in that repository and a working runner scale set.
