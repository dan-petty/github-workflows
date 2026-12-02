## RENAMED Requirements
- FROM: `### Requirement: The tools have the versions of the caller`
- TO: `### Requirement: The tools have the versions of the commit of the workflow`

## MODIFIED Requirements

### Requirement: The tools have the versions of the commit of the workflow
The job SHALL install OpenTofu, tflint and trivy with `mise install --locked` from the `mise.toml` and `mise.lock` of the commit of the workflow, and SHALL run them from the `PATH`. mise SHALL read no config file of the caller, and the job SHALL export no variable of a mise config to its steps.

#### Scenario: A caller config that the pinned mise refuses
- **WHEN** `MISE_CEILING_PATHS=<root> mise install --locked opentofu tflint trivy` runs in a copy of the `mise.toml` and `mise.lock` of this repository in a folder below `<root>`, and the `mise.toml` of `<root>` holds `min_version = "9999.1.0"`
- **THEN** it exits 0

#### Scenario: The lock file of this repository
- **WHEN** `mise install --locked opentofu tflint` runs in this repository
- **THEN** it exits 0 for the platforms `linux-x64` and `linux-arm64` of `mise.lock`
