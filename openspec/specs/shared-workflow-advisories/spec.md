# shared-workflow-advisories Specification

## Purpose

The reusable workflow advisories.yml and its script publish the draft repository security advisories that a release makes due, so that no person has to publish an advisory after the release with its fix ships.

## Requirements

### Requirement: The reusable advisory workflow
The repository SHALL hold `.github/workflows/advisories.yml` as a reusable workflow (`on: workflow_call`) with the input `tag-name`, the secret `RELEASE_APP_PRIVATE_KEY`, the job environment `release`, the job token with `contents: read` only, and a `timeout-minutes` on the job and on each step.

#### Scenario: The workflow checks run
- **WHEN** `actionlint` and `zizmor --offline .github/` run in the repository
- **THEN** both commands exit 0 and report no finding on `.github/workflows/advisories.yml`

### Requirement: The advisory-only App token
The workflow SHALL mint the release App token with `permission-repository-advisories: write` and no other permission. When the mint fails, the workflow MUST write an `::error::` line that names the owner step and fail the job.

#### Scenario: GitHub refuses the App permission
- **WHEN** the first release with the permission runs and the mint step fails
- **THEN** the next step writes an `::error::` line that names the App permission to grant, and the job fails

### Requirement: Select a due draft
The script SHALL mark a draft as due when each `vulnerabilities[].patched_versions` names one version, with an optional leading `v`, at or below the released version in the order of `sort -V`. An empty value, a range and a list SHALL not be due. The selection run SHALL make no request.

#### Scenario: A draft patched in the released version
- **WHEN** `tests/test-publish-advisories.sh` runs `scripts/publish-advisories.sh` with a saved draft list and the tag `v1.4.0`
- **THEN** the script prints the GHSA id of the due draft and the body of the request, and sends no request

#### Scenario: A later version, an empty value, a range and a list
- **WHEN** the test runs the script with drafts whose patched versions are `1.5.0`, empty, `<2.0.0` and a list
- **THEN** the script prints no GHSA id, and prints the reason codes `later-version` and `not-a-version`

### Requirement: Rewrite an untagged patched version
The script SHALL set `patched_versions` to the released version in the body of the request when the due version has no release tag.

#### Scenario: release-please raised the version
- **WHEN** the test runs the script with a due draft whose patched version has no tag
- **THEN** the printed body sets `patched_versions` to `1.4.0`

### Requirement: Skip a draft with a missing field
The script SHALL skip a due draft that has no severity, no description or no package, and SHALL name the missing field.

#### Scenario: A due draft without a severity
- **WHEN** the test runs the script with a due draft whose severity is empty
- **THEN** the script prints the reason code `missing-severity` and no GHSA id

### Requirement: Continue after a refused request
With `--apply`, the script SHALL send one `PATCH` with `state=published` for each due draft. When a request fails, such as with HTTP 422, the script SHALL keep the message of GitHub, go on with the next draft and exit 1 at the end.

#### Scenario: One draft returns HTTP 422
- **WHEN** the test runs the script with `--apply` and a stub `gh` that fails the first draft and accepts the second
- **THEN** the script prints the message of GitHub, patches the second draft and exits 1

### Requirement: Name only the published advisories
The step summary SHALL name only the advisories that the job published. For the other drafts it SHALL give the count and the reason codes, and no id or text.

#### Scenario: One published draft and two other drafts
- **WHEN** the test runs the script with `--apply` on one due draft and two drafts that are not due
- **THEN** the summary names the id of the published draft, gives the count `2` with the reason codes, and holds no other id
