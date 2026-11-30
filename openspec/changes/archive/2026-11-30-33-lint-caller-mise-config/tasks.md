# Tasks

## 1. The workflow

Kind: other.

- [x] 1.1 Set `MISE_CEILING_PATHS` to the workspace for the job `lint` of `.github/workflows/lint.yml`, and give `jdx/mise-action` the input `env: false`
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0

## 2. Documents

Kind: other.

- [x] 2.1 Describe in README.md that the job reads no mise config of the caller, name tar and curl or wget for a self-hosted runner, and describe the ignore of `self-repository` for a local call
  - Verification: read the section "lint.yml"; `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## 3. Live checks on the pull request

Kind: other.

- [x] 3.1 See `Workflows / Lint` pass on the head of the pull request, with no tool of the caller in `mise ls` and no run of `mise env` in its log
  - Verification: the check runs of the head commit (`uv run devops gh api repos/dan-petty/github-workflows/commits/<sha>/check-runs`) and the log of the job
- [x] 3.2 See a commit with a caller config that sets `min_version`, a required variable and `SHELLCHECK_OPTS`, a `.miserc.toml` and a script with SC2086 pass the install steps and fail the step `Run shellcheck`, then remove the commit
  - Verification: the jobs of the run of that commit (`uv run devops gh api repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`)

## Workflow follow-up

- The job `Validate` of `k8s-validate.yml` reads the mise config of the caller too: #34.
