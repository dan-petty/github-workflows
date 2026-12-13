# shared-workflow-labels Specification

## Purpose

The reusable workflow `labels.yml` gives each repository one job that creates each label of its `.github/labels.yml` and updates the color and description of each label that differs, with one pinned open action and with no deletion of a label.

## ADDED Requirements

### Requirement: One job runs the label action with least privilege
The reusable workflow `labels.yml` SHALL have the trigger `on: workflow_call` with the input `runs-on`, whose empty value selects `ubuntu-26.04`. It SHALL set `permissions: {}` at the top level, and its one job SHALL ask for `contents: read` and `issues: write` only. The job SHALL run `crazy-max/ghaction-github-labeler` at a commit SHA with the tag v7.0.0 in a comment, with `skip-delete: true` and `files: .github/labels.yml`, and SHALL run no checkout step.

#### Scenario: The workflow is valid
- **WHEN** `actionlint .github/workflows/labels.yml` and `zizmor --offline .github/` run
- **THEN** both commands exit 0 and report no finding for `.github/workflows/labels.yml`

### Requirement: This repository calls the workflow
This repository SHALL hold `.github/workflows/labels-caller.yml` that calls `./.github/workflows/labels.yml` on a push to `main` that changes `.github/labels.yml`, `.github/workflows/labels-caller.yml` or `.github/workflows/labels.yml`, and on `workflow_dispatch`. The caller SHALL set `permissions: {}` at the top level and grant `contents: read` and `issues: write` on the calling job. `.github/zizmor.yml` SHALL list `labels-caller.yml` in the `self-repository` ignore list.

#### Scenario: The caller is valid
- **WHEN** `actionlint` and `zizmor --offline .github/` run
- **THEN** both commands exit 0
