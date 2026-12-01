# Tasks

## 1. The tools in the standard manifests

Kind: other.

- [x] 1.1 Add `package.json` and `package-lock.json` with Renovate and release-please, move yamllint into the dependency group `lint` of `pyproject.toml`, and run `uv lock`
  - Verification: `mise exec -- npm ci --ignore-scripts` and `uv sync --frozen --only-group lint` exit 0
- [x] 1.2 Run the validator and the schemas of the packages in `tests/test-repository-template.sh`, and remove the two version variables and the custom manager of `.github/renovate.json`
  - Verification: `mise exec -- tests/test-repository-template.sh` exits 0, and `git grep -n '# renovate: datasource' -- tests .github` prints nothing

## 2. The workflow and CI

Kind: other.

- [x] 2.1 Add the steps `Run yamllint` and `Validate the Renovate config` to `.github/workflows/lint.yml`, with uv and Node in its install step
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Delete the job `yaml` of `ci.yml`, and install the npm packages in its job `template`
  - Verification: `mise exec -- actionlint` exits 0
- [x] 2.3 Release an update of uv, Node, yamllint and Renovate as `fix(deps)` in `.github/renovate.json`
  - Verification: `mise exec -- node_modules/.bin/renovate-config-validator --strict` exits 0
- [x] 2.4 Run the run commands of `lint.yml` on `main` of each repository that calls it and of this repository
  - Verification: the results are in the section "Feasibility" of the proposal

## 3. Documents

Kind: other.

- [x] 3.1 Describe the two checks, their config files and the npm packages in README.md and templates/README.md
  - Verification: `git ls-files -z '*.yaml' '*.yml' | xargs -0 -r .venv/bin/yamllint --strict` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- Live check after the push: `Workflows / Lint` passes on the head of the pull request, with the steps `Run yamllint` and `Validate the Renovate config` not skipped, and `Repository template` and `CI gate` pass.
- `--no-global` on the validator call of the template test stays with #32.
- dan-petty/infra deletes its own yamllint step after the release.
