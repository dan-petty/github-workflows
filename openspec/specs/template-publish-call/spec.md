# template-publish-call Specification

## Purpose

The call of a publish workflow of a repository in the release caller of the repository template, so that a repository publishes the files of a release with no change of a file of the template.

## Requirements

### Requirement: The answer renders the call of the publish workflow
With the release flow and an answer `release_publish_permissions` that is not empty, the rendered `.github/workflows/release.yml` SHALL hold the job `publish` with the name `Publish`, which needs the job `release`, calls `./.github/workflows/publish.yml` with the permissions of the answer, passes the inputs `tag-name` and `sha` from the outputs of the job `release`, and passes no secret. The template SHALL NOT render `publish.yml`.

#### Scenario: The answer renders the job
- **WHEN** Copier renders the working tree with `release_flow=true` and `release_publish_permissions={packages: write, contents: write, id-token: write}`, and a git repository of the render holds a `publish.yml` with the inputs `tag-name` and `sha`
- **THEN** `mise exec -- tests/test-repository-template.sh` finds the whole job `publish` with the three permissions and no secret, no rendered `publish.yml`, the answer in `.copier-answers.yml`, and `actionlint` and `zizmor --offline` accept the workflows

#### Scenario: An update adds the call and the next update keeps it
- **WHEN** `copier update` of a render of `v1.0.0` adds the answer `release_publish_permissions={contents: write}`, and a second `copier update --skip-answered --defaults` takes `v1.1.0`
- **THEN** `mise exec -- tests/test-repository-template.sh` finds the job `publish` with `contents: write`, no conflict, and no change in the files of the repository

### Requirement: The call runs for each release that the run reports
The job `publish` SHALL run when the run is not cancelled and the output `release_created` of the job `release` is `true`, also when the job `release` fails. In each other case the run SHALL skip the job.

#### Scenario: The condition of the rendered job
- **WHEN** Copier renders the working tree with `release_flow=true` and a publish permission
- **THEN** `mise exec -- tests/test-repository-template.sh` finds the condition `!cancelled() && needs.release.outputs.release_created == 'true'` in the job `publish`, and `actionlint` accepts it

#### Scenario: A release job that fails after it creates the release
- **WHEN** in a live run, the called release workflow writes the output `release_created` and then fails, and a job of the caller has the condition of the job `publish`
- **THEN** the live check of the run shows that the called job runs with the outputs of the failed job, and that a re-run of that one job gets the same outputs

### Requirement: The default answer adds nothing
With the default answer `{}`, the rendered `.github/workflows/release.yml` SHALL hold only the job `release`, and `.copier-answers.yml` SHALL hold no key `release_publish_permissions`.

#### Scenario: A render with no answer
- **WHEN** Copier renders the working tree with `release_flow=true` and no answer `release_publish_permissions`
- **THEN** `mise exec -- tests/test-repository-template.sh` finds only the job `release` and no key of the answer in `.copier-answers.yml`

### Requirement: The render fails for publish permissions that it cannot render
With the release flow, the render SHALL fail for an answer `release_publish_permissions` that is not a mapping, for a name that is not lowercase words joined by `-`, and for an access other than `read`, `write` or `none`, also when `.copier-answers.yml` holds the answer. Copier SHALL NOT replace a stored mapping that the render refuses with the default.

#### Scenario: Each refused answer of the test
- **WHEN** Copier renders the working tree with the release flow and a list, the empty list, `null`, the text `write-all`, the name `Contents`, a name that holds a newline, or the access `admin`, `true` or a mapping
- **THEN** `copier copy` fails each time with the message `The answer release_publish_permissions`, and `mise exec -- tests/test-repository-template.sh` reports each refusal

#### Scenario: A stored answer that the template refuses
- **WHEN** `.copier-answers.yml` of a render holds `contents: wrtie` in the answer, and `copier recopy --skip-answered --defaults --overwrite` runs
- **THEN** `mise exec -- tests/test-repository-template.sh` finds that the command fails with the message `The answer release_publish_permissions`
