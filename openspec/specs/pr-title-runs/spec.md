# pr-title-runs Specification

## Purpose

The runs of the pull request title check of the reusable workflow `pr-title.yml`: each event of a pull request gets a complete run, so no cancelled check run stays on the head commit and stops a merge.

## Requirements

### Requirement: A later event cancels no run of the title check
The reusable workflow `pr-title.yml`, its caller `.github/workflows/pr-title-caller.yml` and the caller that the repository template renders SHALL set no concurrency group, so that no event of a pull request cancels the title check of an earlier event.

#### Scenario: Two title events on one head commit
- **WHEN** the title of a pull request into `main` changes two times within some seconds
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs?filter=all`, gives no check run `PR title / Semantic PR title` with the conclusion `cancelled`

#### Scenario: The workflows are valid
- **WHEN** `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/workflows/` run in the repository
- **THEN** both exit 0
