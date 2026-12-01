# Tasks

## 1. The publish call

Kind: behavior.

- [x] 1.1 Add the cases to `tests/test-repository-template.sh`: the render with and with no answer `release_publish_permissions`, the whole job `publish`, actionlint and zizmor on it, the declared outputs, the update that adds the answer and the next update, `release-please-config.json` as a file of the repository, each refused answer, also a stored one. See them fail with the template of `main`
  - Verification: `$ mise exec -- tests/test-repository-template.sh`
- [x] 1.2 Add the output `sha` to `.github/workflows/release.yml`
  - Verification: `$ mise exec -- actionlint`
- [x] 1.3 Add the question `release_publish_permissions` to `copier.yml`, its check and the job `publish` to `templates/repository/.github/workflows/release.yml.jinja`, and remove the empty answer in the template of the answers file
  - Verification: `$ mise exec -- tests/test-repository-template.sh`
- [x] 1.4 Add `release-please-config.json` to `_skip_if_exists` of `copier.yml`
  - Verification: `$ mise exec -- tests/test-repository-template.sh`

## 2. The CI job and the documents

Kind: other.

- [x] 2.1 Install zizmor in the job `Repository template` of `.github/workflows/ci.yml`
  - Verification: `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` exit 0
- [x] 2.2 Describe in `README.md` the output `sha`, and in `templates/README.md` the question, the contract of `publish.yml`, the owner of the release-please config and the cases of the test
  - Verification: read the sections; `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## 3. Replays and live runs

Kind: other.

- [x] 3.1 Compare the renders of v0.4.1 and of this change for answer sets without a publish call, and add and remove the answer with `copier update`
  - Verification: manual: render both versions of the template from one scratch git repository, replace each tag and pinned commit with one word, and `diff -r` prints nothing; after the answer `{}` replaces a mapping, the repository equals the render with no answer
- [x] 3.2 Replay the update of each repository that holds `.copier-answers.yml` of this template, with and with no answer
  - Verification: manual: in scratch copies, `copier update --skip-answered --defaults` to v0.4.1 and to a scratch tag of this change give the same files, with the tag and the pinned commit made equal; with `--data release_publish_permissions=<mapping>` and a `publish.yml`, `actionlint` and `zizmor --offline` accept the workflows and `git diff --quiet -- release-please-config.json` exits 0
- [x] 3.3 Run the behavior of GitHub that the call depends on with temporary workflows of a scratch branch
  - Verification: manual: push the workflows to a scratch branch that only they start on, read the jobs and the annotations of each run, re-run one job and the failed jobs, and delete the branch

## Workflow follow-up

- After the release that holds this change, dan-petty/devops-cli takes it with the answer and its `publish.yml` (dan-petty/devops-cli#7980).
- Pending a person: the first release of a repository with the answer shows that the output `sha` of the reusable release workflow is the commit that the release tags.
