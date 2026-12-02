# shared-workflow-lint Specification

## Purpose

The reusable workflow `lint.yml` gives each repository one job that lints its GitHub Actions workflows and its shell scripts, and the YAML files and the Renovate config of a repository that keeps their config, with the linter versions of the release that the repository pins.

## Requirements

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

### Requirement: The caller grants the read of its contents
The job `Lint` SHALL ask for the permission `contents: read` and for no other permission. A caller SHALL grant that permission on the calling job.

#### Scenario: A caller with the grant
- **WHEN** `ci.yml`, which sets `permissions: {}`, calls `lint.yml` from a job with `contents: read`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the job `Workflows / Lint`

#### Scenario: A caller with no grant
- **WHEN** a workflow with `permissions: {}` calls `lint.yml` from a job with no permission
- **THEN** the live check of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>`, gives the conclusion `startup_failure`

### Requirement: The job lints the YAML files of a caller with a yamllint config
When the root of the caller holds `.yamllint`, `.yamllint.yaml` or `.yamllint.yml`, the job SHALL run `yamllint --strict` with that config on each `*.yaml` and `*.yml` file that git tracks. With no such file, the job SHALL skip the step.

#### Scenario: A finding in a tracked file
- **WHEN** `git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict` runs in a repository whose tracked YAML file holds a duplicate key
- **THEN** it exits non-zero and names the file

#### Scenario: A file that the config ignores
- **WHEN** the same command runs in that repository, and the config of the repository ignores the file
- **THEN** it exits 0

#### Scenario: The repository of the workflows
- **WHEN** `ci.yml` calls `./.github/workflows/lint.yml` for this repository, which holds `.yamllint.yaml`
- **THEN** the live check of the steps of the job `Workflows / Lint` gives the step `Run yamllint` with the conclusion `success`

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

### Requirement: Extra Renovate config files are validated
`lint.yml` SHALL declare the `string` input `renovate-config-files`, with one path on each line, relative to the root of the caller. When it is not empty, the job SHALL run the action suzuki-shunsuke/github-action-renovate-config-validator, pinned to a commit, with `--strict` and `config_file_path` set to the input, after the step of the default locations, which SHALL not change. When it is empty, the job SHALL skip the step.

#### Scenario: A valid extra file
- **WHEN** `ci.yml` calls `./.github/workflows/lint.yml` with `renovate-config-files` set to `tests/fixtures/renovate/extra.json`
- **THEN** the live check of the steps of the job `Workflows / Lint` gives the step `Validate the extra Renovate config files` with the conclusion `success`

#### Scenario: An extra file with a global option
- **WHEN** the action runs with `config_file_path` set to a file that sets `autodiscover`
- **THEN** the step fails

#### Scenario: A caller with no input
- **WHEN** a caller does not set `renovate-config-files`
- **THEN** the live check of the steps of the job gives the step `Validate the extra Renovate config files` with the conclusion `skipped`
