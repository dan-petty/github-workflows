# Tasks

## 1. The workflow

Kind: other.

- [x] 1.1 Set `MISE_CEILING_PATHS` to the workspace for the job `validate` of `.github/workflows/k8s-validate.yml`, and give `jdx/mise-action` the input `env: false`
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0, and so do the commands of the jobs K8s, kube-linter config and K8s script (README.md, "Checks")

## 2. Documents

Kind: other.

- [x] 2.1 Describe in README.md and in the header comment of the workflow that the job reads no mise config of the caller
  - Verification: read the section "k8s-validate.yml"; `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## 3. Replay of the job

Kind: other.

- [x] 3.1 Replay the job of the commit before the change and of the changed workflow, with each mise config of the table in proposal.md
  - Verification: manual: check out a copy of this repository as the caller and the sparse files of the workflow into `.workflow-source` below it; run `dist/index.js` of `jdx/mise-action` at the pinned commit with the inputs of the step, then the script of each `run` step with the variables of `GITHUB_ENV` and `GITHUB_PATH`; each run gives the result of its cell in the table
- [x] 3.2 Run the command of the first scenario of the spec with and with no `MISE_CEILING_PATHS`
  - Verification: manual: with the variable the command exits 0, and with no variable it exits 1 on the `min_version` of `<root>`
