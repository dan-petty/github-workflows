# shared-workflow-pre-commit Specification

## Purpose

The reusable workflow `pre-commit.yml`, which runs the pre-commit hooks of a repository on each pull request, and the callers of it and of `private-data.yml` that the repository template renders, so that a person, an agent and CI run the same hooks.

## Requirements

### Requirement: Pull request runs all pre-commit hooks
The reusable workflow `.github/workflows/pre-commit.yml` SHALL run one job with the name `Run` in a container with the devtools image. The job SHALL check out the repository of the caller and run `pre-commit run --all-files`, and SHALL ask for the permission `contents: read` only. The template SHALL render a caller `.github/workflows/pre-commit.yml`.

#### Scenario: The workflow is valid
- **WHEN** `actionlint` and `zizmor --offline .github/` run in this repository in the devtools image
- **THEN** both exit 0

#### Scenario: A hook violation fails the pull request check
- **WHEN** a live check adds a file with trailing whitespace to a pull request of a rendered template repository
- **THEN** the job `pre-commit` fails and names `trailing-whitespace`

### Requirement: The template renders a caller of the secret scan
The template SHALL render a caller `.github/workflows/private-data.yml` of the reusable workflow `private-data.yml`, which passes the secret `PRIVATE_DOMAINS` by name.

#### Scenario: The rendered caller passes the validators
- **WHEN** `tests/test-repository-template.sh` renders the template and runs `actionlint` on the render in the devtools image
- **THEN** `actionlint` exits 0 and the render holds the caller `.github/workflows/private-data.yml`

### Requirement: New callers set the pull request trigger and concurrency
Each new caller of `pre-commit.yml` and `private-data.yml` SHALL run on `pull_request` only and SHALL set the concurrency group `${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}` with `cancel-in-progress` set to `${{ github.event_name == 'pull_request' }}`. The title caller SHALL keep no concurrency group, as `pr-title-runs` requires.

#### Scenario: The callers of the render set the trigger and the group
- **WHEN** `tests/test-repository-template.sh` renders the template in the devtools image
- **THEN** each of the two callers has the trigger `pull_request` only and the group and `cancel-in-progress` above, and the title caller has no `concurrency` key

#### Scenario: A newer pull request run cancels the older hook run
- **WHEN** a live check updates a pull request twice in a row on a rendered template repository
- **THEN** the earlier `pre-commit` run is cancelled and the title check runs to completion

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
