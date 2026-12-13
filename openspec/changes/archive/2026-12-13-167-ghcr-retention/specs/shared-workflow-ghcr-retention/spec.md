# shared-workflow-ghcr-retention Specification

## Purpose

The reusable workflow `ghcr-retention.yml` gives each repository one job that deletes old versions of its container packages in GitHub Container Registry, with the tag, age and dry-run inputs of one pinned open action.

## ADDED Requirements

### Requirement: One job runs the retention action with the token of the caller
The reusable workflow `ghcr-retention.yml` SHALL have the trigger `on: workflow_call` only, and SHALL run one job that runs `dataaxiom/ghcr-cleanup-action` at a commit SHA with the version in a comment. The workflow SHALL set `permissions: {}`, and the job SHALL ask for the permission `packages: write` only and SHALL pass `github.token` as the token of the action.

#### Scenario: The workflow is valid
- **WHEN** `actionlint` and `zizmor --offline .github/` run
- **THEN** they report no error for `.github/workflows/ghcr-retention.yml`

#### Scenario: The test of the workflow
- **WHEN** `tests/test-ghcr-retention.sh` runs
- **THEN** it exits with code 0 and prints `all checks passed`

### Requirement: Each input goes to the action input of the same name
The workflow SHALL declare `packages` as a required `string` input, `delete-tags`, `exclude-tags`, `older-than` and `runs-on` as `string` inputs with an empty default, and `delete-untagged`, `delete-orphaned-images`, `delete-ghost-images` and `dry-run` as `boolean` inputs with the default `false`. The step of the action SHALL pass each of these inputs, except `runs-on`, to the action input of the same name.

#### Scenario: The inputs and their map
- **WHEN** `tests/test-ghcr-retention.sh` runs
- **THEN** it reports each input with its type, its default and its required flag, and the map of each input to the action input of the same name

### Requirement: An empty runner input keeps the GitHub-hosted runner
When a caller passes no `runs-on` input, or an empty value, the job SHALL run on the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: A caller passes a dry run
- **WHEN** a caller of dan-petty/devops-cli runs the workflow of a release with `dry-run: true`
- **THEN** the live check of the jobs of the run, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives the label `ubuntu-26.04` for the job `GHCR retention`, and the log of the step lists no `v*`, `latest` or `buildcache` tag
