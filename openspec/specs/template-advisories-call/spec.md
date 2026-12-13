# template-advisories-call Specification

## Purpose

The call of the reusable advisory workflow in the release caller of the repository template, so that a repository publishes its due advisories after each release with no change of a file of the template.

## Requirements

### Requirement: The release caller calls the advisory workflow
With the release flow, the rendered `.github/workflows/release.yml` SHALL hold the job `advisories` with the name `Advisories`. The job SHALL call `dan-petty/github-workflows/.github/workflows/advisories.yml` at the commit of the template, pass the input `tag-name` from the output of the job `release`, pass the secret `RELEASE_APP_PRIVATE_KEY` by name, and grant `contents: read`.

#### Scenario: The rendered job calls the workflow
- **WHEN** `tests/test-repository-template.sh` renders the template with the release flow
- **THEN** the rendered job `advisories` holds the call, the input, the secret by name and `contents: read`, and `actionlint` and `zizmor --offline` accept the workflow

### Requirement: The call runs after the release and the publish job
The job `advisories` SHALL need the job `release`, and also the job `publish` when the answers render one. It SHALL run only in a run that created a release, and with a job `publish` only when that job succeeded.

#### Scenario: The jobs that the call needs
- **WHEN** `tests/test-repository-template.sh` renders the template with the release flow, with and without the answer `release_publish_permissions`
- **THEN** the rendered job `advisories` needs `release`, or `release` and `publish`

#### Scenario: This repository holds the called workflow
- **WHEN** `tests/test-repository-template.sh` checks each workflow that a rendered caller calls
- **THEN** it finds `.github/workflows/advisories.yml` with `on.workflow_call`
