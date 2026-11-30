# shared-workflow-lint Specification

## Purpose

The reusable workflow `lint.yml` gives each repository one job that lints its GitHub Actions workflows and its shell scripts, with the linter versions of the release that the repository pins.

## Requirements

### Requirement: One job lints the workflows and shell scripts of the caller
The reusable workflow `lint.yml` SHALL run one job with the name `Lint` on the repository of the caller. The job SHALL run actionlint, shellcheck on each `*.sh` file that git tracks, and zizmor with offline audits on `.github/`, each with the config file that the caller keeps for it. The job SHALL fail when a linter reports a finding or when git cannot list the files. The job SHALL need no Docker.

#### Scenario: A repository with no finding
- **WHEN** a pull request of this repository runs the job `workflows` of `ci.yml`, which calls `./.github/workflows/lint.yml`
- **THEN** the live check of the check runs of the head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives `Workflows / Lint` with the conclusion `success`

#### Scenario: A shell script with a finding
- **WHEN** a head commit holds a tracked `*.sh` file with a shellcheck finding
- **THEN** the live check of the check runs of that commit gives `Workflows / Lint` with the conclusion `failure`

#### Scenario: A repository with no shell script
- **WHEN** `bash -o pipefail -c "git ls-files -z '*.sh' | xargs -0 -r mise exec -- shellcheck"` runs in a repository that tracks no `*.sh` file
- **THEN** it exits 0

#### Scenario: A caller with no config entry for the hosted runner
- **WHEN** `mise exec -- actionlint -ignore 'label "ubuntu-26.04" is unknown'` checks a workflow with `runs-on: ubuntu-26.04` in a repository with no actionlint config file
- **THEN** it exits 0

### Requirement: The linters have the versions of the called commit
The job SHALL install actionlint, shellcheck and zizmor with `mise install --locked` from the `mise.toml` and `mise.lock` of the commit of `lint.yml`. A `mise.toml` of the caller SHALL NOT change their versions.

#### Scenario: A caller pins another version
- **WHEN** `mise install --locked actionlint shellcheck zizmor` and `mise bin-paths actionlint shellcheck zizmor` run in a copy of the `mise.toml` and `mise.lock` of this repository, below a folder whose `mise.toml` pins another version of shellcheck
- **THEN** each folder that `mise bin-paths` prints has the version of the copy

### Requirement: The caller grants the read of its contents
The job `Lint` SHALL ask for the permission `contents: read` and for no other permission. A caller SHALL grant that permission on the calling job.

#### Scenario: A caller with the grant
- **WHEN** `ci.yml`, which sets `permissions: {}`, calls `lint.yml` from a job with `contents: read`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the job `Workflows / Lint`

#### Scenario: A caller with no grant
- **WHEN** a workflow with `permissions: {}` calls `lint.yml` from a job with no permission
- **THEN** the live check of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>`, gives the conclusion `startup_failure`

### Requirement: The job reads no mise config of the caller
mise in the job `Lint` SHALL read no config file at or above the root of the checkout of the caller. A mise config file of the caller SHALL NOT fail the job, and SHALL NOT set a variable of a step of the job.

#### Scenario: A caller config that the pinned mise refuses
- **WHEN** `MISE_CEILING_PATHS=<root> mise install --locked actionlint shellcheck zizmor` runs in a copy of the `mise.toml` and `mise.lock` of this repository in a folder below `<root>`, and the `mise.toml` of `<root>` holds `min_version = "9999.1.0"`
- **THEN** it exits 0

#### Scenario: A caller config that sets an option of shellcheck
- **WHEN** a head commit holds a root `mise.local.toml` whose `[env]` sets `SHELLCHECK_OPTS` to `-e SC2086`, and a tracked `*.sh` file with the finding SC2086
- **THEN** the live check of the check runs of that commit gives `Workflows / Lint` with the conclusion `failure`

#### Scenario: A run of the job
- **WHEN** `ci.yml` runs the job `workflows` on this repository, which has a root `mise.toml`
- **THEN** the live check of the log of the job, `GET /repos/dan-petty/github-workflows/actions/jobs/<job-id>/logs`, shows no tool in the output of `mise ls` and no run of `mise env`
