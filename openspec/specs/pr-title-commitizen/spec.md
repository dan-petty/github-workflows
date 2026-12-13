# pr-title-commitizen Specification

## Purpose

The pull request title check of the reusable workflow `pr-title.yml`, which runs `cz check` of commitizen on the title, so that each repository that calls it gets the conventional types and any scope with no list of scopes.

## Requirements

### Requirement: The pull request title check uses commitizen
The reusable workflow `.github/workflows/pr-title.yml` SHALL run in a container with the devtools image (1.13.7 or newer) and check out the repository of the caller. It SHALL run `cz check --allowed-prefixes --message-length-limit 72 --message "$PR_TITLE"` with no `--config`. It SHALL declare no input `scopes`, SHALL set no `subjectPattern`, and SHALL keep the job name `Semantic PR title`, so the required check name stays `PR title / Semantic PR title`.

#### Scenario: A conventional title with a scope passes
- **WHEN** `tests/test-repository-template.sh` runs the command of the step of `pr-title.yml` with `PR_TITLE` set to `feat(api)!: add the endpoint` in a folder with no commitizen configuration in the devtools image
- **THEN** the command exits 0

#### Scenario: A non-conventional title fails
- **WHEN** the same test runs the same command with `PR_TITLE` set to `bad title`
- **THEN** the command exits non-zero

#### Scenario: A title of 73 characters fails
- **WHEN** the same test runs the same command with a conventional title of 73 characters
- **THEN** the command exits non-zero

#### Scenario: A non-conventional title fails the required check
- **WHEN** a live check opens a pull request of a rendered template repository with the title `bad title`
- **THEN** the required check `PR title / Semantic PR title` fails

### Requirement: No text names a list of title scopes
Each text of this repository that describes the title check SHALL say that the check takes no list of scopes: `.github/workflows/pr-title.yml`, `.github/workflows/pr-title-caller.yml`, `.github/labels.yml`, the templates of the title caller and of the labels file, the help of the question `scopes` in `copier.yml`, `templates/README.md`, `README.md`, and the helpers of `tests/test-repository-template.sh`.

#### Scenario: No stale scope-list rule remains
- **WHEN** `grep -n -E 'subjectPattern|The scope is optional|The input is required|must be in the input scopes|the title check accepts it|A caller gives the scopes|title_scopes|label_scopes'` runs on those files in the devtools image
- **THEN** the command exits 1 with no match
