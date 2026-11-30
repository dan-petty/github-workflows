## REMOVED Requirements

### Requirement: The title check accepts the scopes of the shared automation in every repository
**Reason**: `scripts/pr-title-scopes.sh` is deleted. The caller gives the scopes in the input `scopes`.
**Migration**: The title caller of the repository template passes `ci`, `deps`, `docs`, `main`, `spec` and the scopes of the answer `scopes`. A caller that a person wrote lists them in `scopes`.

### Requirement: The title check needs a labels file with a list
**Reason**: The title check reads no file of the caller.
**Migration**: None. A caller that passes no `scopes` input does not start.

## ADDED Requirements

### Requirement: A caller gives the scopes of the title check
The reusable workflow `pr-title.yml` SHALL declare the required `string` input `scopes`, and SHALL pass it with no change to the input `scopes` of action-semantic-pull-request. Its job SHALL check out no file and SHALL ask for the permission `pull-requests: read` only.

#### Scenario: A title with a scope of the list
- **WHEN** the title of a pull request into `main` of this repository gives the scope `ci`
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives `PR title / Semantic PR title` with the conclusion `success`

#### Scenario: A title with another scope
- **WHEN** the title of that pull request changes to give a scope that `pr-title-caller.yml` does not list
- **THEN** the live check of the same check runs gives a new `PR title / Semantic PR title` with the conclusion `failure`

#### Scenario: A caller with no scopes input
- **WHEN** `mise exec -- actionlint` checks a caller of `./.github/workflows/pr-title.yml` that passes no `scopes`
- **THEN** it reports that the input `scopes` is required

### Requirement: The title check reads the title only
The reusable workflow `pr-title.yml` SHALL check the title of the pull request, and SHALL NOT check the subject of a commit. A repository that calls it SHALL take the subject of a squash commit from the pull request title.

#### Scenario: A pull request with one commit
- **WHEN** a pull request of one commit, whose subject is not a Conventional Commit, has a valid title
- **THEN** the live check of the check runs of its head commit gives `PR title / Semantic PR title` with the conclusion `success`

#### Scenario: The squash setting of this repository
- **WHEN** the live check `GET /repos/dan-petty/github-workflows` runs
- **THEN** it gives `squash_merge_commit_title` `PR_TITLE`

### Requirement: The template caller passes the scopes of the answers
The title caller that the repository template renders SHALL pass in `scopes` each scope of the answer `scopes` and `ci`, `deps`, `docs`, `main` and `spec`, each once and one on each line.

#### Scenario: Each answer set renders the scopes of its labels
- **WHEN** Copier renders the working tree with each answer set of the template test
- **THEN** `mise exec -- tests/test-repository-template.sh` finds in each title caller the scope of each `scope/*` label of the same render, `main` and `spec`, each once

#### Scenario: An answer that names a scope of the template
- **WHEN** Copier renders the working tree with `release_flow=true` and `scopes=api, worker,docs`
- **THEN** `mise exec -- tests/test-repository-template.sh` finds the scopes `api`, `ci`, `deps`, `docs`, `main`, `spec` and `worker`

#### Scenario: A repository adds a scope
- **WHEN** `copier update --skip-answered --defaults --vcs-ref=:current: --data scopes=api` runs on a render of the tag `v1.0.0`
- **THEN** `mise exec -- tests/test-repository-template.sh` finds the scope `api` in the title caller, and each caller pins the commit that it pinned before
