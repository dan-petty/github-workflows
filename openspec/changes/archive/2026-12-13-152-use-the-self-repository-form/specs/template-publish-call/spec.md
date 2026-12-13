## MODIFIED Requirements

### Requirement: The answer renders the call of the publish workflow
With the release flow and an answer `release_publish_permissions` that is not empty, the rendered `.github/workflows/release.yml` SHALL hold the job `publish` with the name `Publish`, which needs the job `release`, calls `$/.github/workflows/publish.yml` with the permissions of the answer, passes the inputs `tag-name` and `sha` from the outputs of the job `release`, and passes no secret. The template SHALL NOT render `publish.yml`.

#### Scenario: The answer renders the job
- **WHEN** Copier renders the working tree with `release_flow=true` and `release_publish_permissions={packages: write, contents: write, id-token: write}`, and a git repository of the render holds a `publish.yml` with the inputs `tag-name` and `sha`
- **THEN** `tests/test-repository-template.sh` finds the whole job `publish` with the three permissions and no secret, no rendered `publish.yml`, the answer in `.copier-answers.yml`, and `actionlint` and `zizmor --offline` accept the workflows

#### Scenario: An update adds the call and the next update keeps it
- **WHEN** `copier update` of a render of `v1.0.0` adds the answer `release_publish_permissions={contents: write}`, and a second `copier update --skip-answered --defaults` takes `v1.1.0`
- **THEN** `tests/test-repository-template.sh` finds the job `publish` with `contents: write`, no conflict, and no change in the files of the repository
