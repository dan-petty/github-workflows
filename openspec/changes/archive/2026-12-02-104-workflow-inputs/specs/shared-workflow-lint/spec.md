## ADDED Requirements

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
