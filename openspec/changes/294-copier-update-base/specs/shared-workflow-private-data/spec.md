## MODIFIED Requirements

### Requirement: The repository template excludes `private-data.yml` when `private_data_workflow` is false
`copier.yml` SHALL declare `private_data_workflow` (`type: bool`, default `true`), omitted from `.copier-answers.yml` when `true`. When `false`, `_exclude` SHALL omit `.github/workflows/private-data.yml` from the render. A missing `private_data_workflow`, as in the old render of `copier update` from a release before the question, SHALL keep the file.

#### Scenario: Default render keeps `private-data.yml` and omits the key
- **WHEN** `tests/test-repository-template.sh` renders the template with defaults
- **THEN** `.github/workflows/private-data.yml` exists and `.copier-answers.yml` holds no `private_data_workflow` key

#### Scenario: Setting `private_data_workflow` to false omits `private-data.yml`
- **WHEN** `tests/test-repository-template.sh` renders the template with `private_data_workflow=false`
- **THEN** `.github/workflows/private-data.yml` is absent and the remaining workflows pass `actionlint`

#### Scenario: An update from a release before the question
- **WHEN** `tests/test-repository-template.sh` renders a release with no question `private_data_workflow` and updates it to the next release with `copier update --skip-answered --defaults`
- **THEN** `.github/workflows/private-data.yml` holds no conflict marker and no `.rej` file exists
