## ADDED Requirements

### Requirement: The repository template excludes `private-data.yml` when `private_data_workflow` is false
`copier.yml` SHALL declare `private_data_workflow` (`type: bool`, default `true`), omitted from `.copier-answers.yml` when `true`. When `false`, `_exclude` SHALL omit `.github/workflows/private-data.yml` from the render.

#### Scenario: Default render keeps `private-data.yml` and omits the key
- **WHEN** `tests/test-repository-template.sh` renders the template with defaults
- **THEN** `.github/workflows/private-data.yml` exists and `.copier-answers.yml` holds no `private_data_workflow` key

#### Scenario: Setting `private_data_workflow` to false omits `private-data.yml`
- **WHEN** `tests/test-repository-template.sh` renders the template with `private_data_workflow=false`
- **THEN** `.github/workflows/private-data.yml` is absent and the remaining workflows pass `actionlint`
