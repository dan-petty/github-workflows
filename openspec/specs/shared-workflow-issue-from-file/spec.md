# shared-workflow-issue-from-file Specification

## Purpose

The reusable workflow `issue-from-file.yml` gives each repository one job that creates an issue from a Markdown file, with one pinned open action, so that a caller only holds the schedule and the text.

## Requirements

### Requirement: One job creates the issue with least privilege
The reusable workflow `issue-from-file.yml` SHALL have the trigger `on: workflow_call` with the inputs `title`, `content-filepath`, `labels` and `runs-on`, and the output `issue-number`. It SHALL set `permissions: {}` at the top level, and its one job SHALL ask for `contents: read` and `issues: write` only. The job SHALL run `peter-evans/create-issue-from-file` at a commit SHA with its tag in a comment.

#### Scenario: The workflow is valid
- **WHEN** `actionlint .github/workflows/issue-from-file.yml` and `zizmor --offline .github/` run
- **THEN** both commands exit 0

### Requirement: A missing file fails the job
The job SHALL fail before the action runs when the file of `content-filepath` is missing or empty.

#### Scenario: The file is missing
- **WHEN** a caller gives a path with no file
- **THEN** the live check of the run gives the result `failure` for the job, and the repository has no new issue
