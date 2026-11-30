## ADDED Requirements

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
