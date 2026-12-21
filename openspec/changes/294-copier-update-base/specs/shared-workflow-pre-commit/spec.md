## MODIFIED Requirements

### Requirement: The repository template excludes `pre-commit.yml` when `pre_commit_workflow` is false
`copier.yml` SHALL declare `pre_commit_workflow` (`type: bool`, default `true`), omitted from `.copier-answers.yml` when `true`. When `false`, `_exclude` SHALL omit `.github/workflows/pre-commit.yml` from the render. A missing `pre_commit_workflow`, as in the old render of `copier update` from a release before the question, SHALL keep the file.

#### Scenario: Default render keeps `pre-commit.yml` and omits the key
- **WHEN** `tests/test-repository-template.sh` renders the template with defaults
- **THEN** `.github/workflows/pre-commit.yml` exists and `.copier-answers.yml` holds no `pre_commit_workflow` key

#### Scenario: Setting `pre_commit_workflow` to false omits `pre-commit.yml`
- **WHEN** `tests/test-repository-template.sh` renders the template with `pre_commit_workflow=false`
- **THEN** `.github/workflows/pre-commit.yml` is absent and the remaining workflows pass `actionlint`

#### Scenario: An update from a release before the question
- **WHEN** `tests/test-repository-template.sh` renders a release with no question `pre_commit_workflow` and updates it to the next release with `copier update --skip-answered --defaults`
- **THEN** `.github/workflows/pre-commit.yml` holds no conflict marker and no `.rej` file exists
