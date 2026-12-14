# pr-title-scopes Specification

## Purpose

The scopes that the pull request title check of the reusable workflow `pr-title.yml` accepts in a repository that calls it.

## Requirements

### Requirement: The title check reads the title only
The reusable workflow `pr-title.yml` SHALL check the title of the pull request, and SHALL NOT check the subject of a commit. A repository that calls it SHALL take the subject of a squash commit from the pull request title.

#### Scenario: A pull request with one commit
- **WHEN** a pull request of one commit, whose subject is not a Conventional Commit, has a valid title
- **THEN** the live check of the check runs of its head commit gives `PR title / Semantic PR title` with the conclusion `success`

#### Scenario: The squash setting of this repository
- **WHEN** the live check `GET /repos/dan-petty/github-workflows` runs
- **THEN** it gives `squash_merge_commit_title` `PR_TITLE`

### Requirement: The header of the labels template names the source of the scopes

The header comment of `.github/labels.yml`, which `templates/repository/.github/labels.yml.jinja` renders, SHALL state that the Copier answer `scopes` gives the labels `scope/*`, and that the title check reads no labels file and takes no list of scopes. It SHALL hold no sentence that the check accepts the scope of a label of that file.

#### Scenario: The header of the template names the answer scopes

- **WHEN** `bash tests/test-repository-template.sh` runs in the devtools image
- **THEN** each case whose name starts `labels template header:` passes: the header of `templates/repository/.github/labels.yml.jinja` names the answer `scopes`, holds the text `scope/*` and the text `no labels file`, and holds no text `PR title check accepts the scope of`

#### Scenario: The header keeps the labels of the render

- **WHEN** Copier renders the working tree with each answer set of the template test
- **THEN** `tests/test-repository-template.sh` finds the same labels `scope/*`, their descriptions, the two `autorelease:` labels of the release flow and each label of the answer `extra_labels` in `.github/labels.yml`, and `yamllint --strict` accepts the file
