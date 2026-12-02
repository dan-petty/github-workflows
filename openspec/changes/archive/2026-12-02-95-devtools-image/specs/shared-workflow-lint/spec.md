## MODIFIED Requirements

### Requirement: One job lints the workflows and shell scripts of the caller
The reusable workflow `lint.yml` SHALL run one job with the name `Lint` on the repository of the caller. The job SHALL run actionlint, shellcheck on each `*.sh` file that git tracks, and zizmor with offline audits on `.github/`, each with the config file that the caller keeps for it. The job SHALL fail when a linter reports a finding or when git cannot list the files.

#### Scenario: A repository with no finding
- **WHEN** a pull request of this repository runs the job `workflows` of `ci.yml`, which calls `./.github/workflows/lint.yml`
- **THEN** the live check of the check runs of the head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives `Workflows / Lint` with the conclusion `success`

#### Scenario: A shell script with a finding
- **WHEN** a head commit holds a tracked `*.sh` file with a shellcheck finding
- **THEN** the live check of the check runs of that commit gives `Workflows / Lint` with the conclusion `failure`

#### Scenario: A repository with no shell script
- **WHEN** `bash -o pipefail -c "git ls-files -z '*.sh' | xargs -0 -r shellcheck"` runs in a repository that tracks no `*.sh` file
- **THEN** it exits 0

#### Scenario: A caller with no config entry for the hosted runner
- **WHEN** `actionlint` checks a workflow with `runs-on: ubuntu-26.04` in a repository with no actionlint config file
- **THEN** it exits 0

## REMOVED Requirements

### Requirement: The linters have the versions of the called commit
**Reason**: The linters come from the devtools image, not from `mise.toml`, `uv.lock` and `package-lock.json` of the called commit.
**Migration**: The requirement "The job runs in the devtools image" replaces it.

### Requirement: The job reads no mise config of the caller
**Reason**: The job runs no mise, so no mise config of a caller can reach it.
**Migration**: None.

### Requirement: The job validates the Renovate config of a caller
**Reason**: The action of the requirement "The Renovate config check is a published action" replaces the validator of the npm package.
**Migration**: None.

## ADDED Requirements

### Requirement: The job runs in the devtools image
The job `Lint` SHALL run in a container with the devtools image, named as a tag with its digest in `container: image:`, and SHALL call actionlint, shellcheck, zizmor and yamllint from `PATH`. The job SHALL install no package, and no tool file of the caller SHALL change a version.

#### Scenario: The linters of the image
- **WHEN** `actionlint`, `zizmor --offline .github/` and `yamllint --strict` run in the image of the workflow on this repository
- **THEN** each exits 0

#### Scenario: The image line
- **WHEN** Renovate finds a newer tag of the image and runs with `--platform=local`
- **THEN** the update of `lint.yml` is on a branch `renovate/released-*` with `fix(deps):`

### Requirement: The Renovate config check is a published action
When the caller holds a Renovate config file at a default location of Renovate, other than `package.json`, the job SHALL run the action suzuki-shunsuke/github-action-renovate-config-validator, pinned to a commit, with `--strict` and with the Node of the image. With no such file, the job SHALL skip the step.

#### Scenario: A repository config with a global option
- **WHEN** the action runs in a folder whose `.github/renovate.json` sets `autodiscover`
- **THEN** the step fails

#### Scenario: A valid config
- **WHEN** `ci.yml` calls `./.github/workflows/lint.yml` for this repository, which holds `.github/renovate.json`
- **THEN** the live check of the steps of the job `Workflows / Lint` gives the step `Validate the Renovate config` with the conclusion `success`

#### Scenario: A caller with no Renovate config
- **WHEN** a repository with no Renovate config file calls the workflow
- **THEN** the live check of the steps of the job gives the step `Validate the Renovate config` with the conclusion `skipped`
