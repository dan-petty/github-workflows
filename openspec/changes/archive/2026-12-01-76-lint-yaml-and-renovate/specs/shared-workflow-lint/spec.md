## ADDED Requirements

### Requirement: The job lints the YAML files of a caller with a yamllint config
When the root of the caller holds `.yamllint`, `.yamllint.yaml` or `.yamllint.yml`, the job SHALL run `yamllint --strict` with that config on each `*.yaml` and `*.yml` file that git tracks. With no such file, the job SHALL skip the step.

#### Scenario: A finding in a tracked file
- **WHEN** `git ls-files -z '*.yaml' '*.yml' | xargs -0 -r .venv/bin/yamllint --strict` runs in a repository whose tracked YAML file holds a duplicate key
- **THEN** it exits non-zero and names the file

#### Scenario: A file that the config ignores
- **WHEN** the same command runs in that repository, and the config of the repository ignores the file
- **THEN** it exits 0

#### Scenario: The repository of the workflows
- **WHEN** `ci.yml` calls `./.github/workflows/lint.yml` for this repository, which holds `.yamllint.yaml`
- **THEN** the live check of the steps of the job `Workflows / Lint` gives the step `Run yamllint` with the conclusion `success`

### Requirement: The job validates the Renovate config of a caller
When the caller holds a Renovate config file at a default location of Renovate, other than `package.json`, the job SHALL run `renovate-config-validator --strict` with no file argument in the root of the caller, so that the validator checks the file as a repository config. With no such file, the job SHALL skip the step.

#### Scenario: A repository config with a global option
- **WHEN** `node_modules/.bin/renovate-config-validator --strict` runs in a folder whose `.github/renovate.json` sets `autodiscover`
- **THEN** it exits non-zero

#### Scenario: A valid config
- **WHEN** `node_modules/.bin/renovate-config-validator --strict` runs in this repository
- **THEN** it exits 0 and names `.github/renovate.json`

#### Scenario: A caller with no Renovate config
- **WHEN** a repository with no Renovate config file calls the workflow
- **THEN** the live check of the steps of the job gives the step `Validate the Renovate config` with the conclusion `skipped`

## MODIFIED Requirements

### Requirement: The linters have the versions of the called commit
The job SHALL install actionlint, shellcheck, zizmor, uv and Node with `mise install --locked` from the `mise.toml` and `mise.lock` of the commit of `lint.yml`, yamllint with `uv sync --frozen --only-group lint` from its `pyproject.toml` and `uv.lock`, and Renovate with `npm ci --omit=dev` from its `package.json` and `package-lock.json`. No tool file of the caller SHALL change their versions, and no script SHALL name a version.

#### Scenario: A caller pins another version
- **WHEN** `mise install --locked actionlint node shellcheck uv zizmor` and `mise bin-paths actionlint node shellcheck uv zizmor` run in a copy of the `mise.toml` and `mise.lock` of this repository, below a folder whose `mise.toml` pins another version of shellcheck
- **THEN** each folder that `mise bin-paths` prints has the version of the copy

#### Scenario: A caller with its own Python version and npm settings
- **WHEN** the steps of the job run in a checkout whose `.python-version`, `uv.toml` and `.npmrc` select another Python and another registry
- **THEN** uv and npm install the packages of the lock files of this repository
