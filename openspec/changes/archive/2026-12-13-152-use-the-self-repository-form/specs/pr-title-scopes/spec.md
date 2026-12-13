## MODIFIED Requirements

### Requirement: A caller gives the scopes of the title check
The reusable workflow `pr-title.yml` SHALL declare the required `string` input `scopes`, and SHALL pass it with no change to the input `scopes` of action-semantic-pull-request. Its job SHALL check out no file and SHALL ask for the permission `pull-requests: read` only.

#### Scenario: A title with a scope of the list
- **WHEN** the title of a pull request into `main` of this repository gives the scope `ci`
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives `PR title / Semantic PR title` with the conclusion `success`

#### Scenario: A title with another scope
- **WHEN** the title of that pull request changes to give a scope that `pr-title-caller.yml` does not list
- **THEN** the live check of the same check runs gives a new `PR title / Semantic PR title` with the conclusion `failure`

#### Scenario: A caller with no scopes input
- **WHEN** `actionlint` checks a caller of `$/.github/workflows/pr-title.yml` that passes no `scopes`
- **THEN** it reports that the input `scopes` is required
