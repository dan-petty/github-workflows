# Proposal

## Why

Issue #168: owner direction of 2026-11-13 is that advisories publish automatically. A draft repository security advisory stays a draft until a person publishes it after the release with its fix ships. `GITHUB_TOKEN` has no permission for repository advisories, and the release workflow of this repository already mints the release App token. So the publish job lives in this repository, as a reusable workflow that each consumer release caller calls.

## What Changes

- Add the script `scripts/publish-advisories.sh`. It selects the due drafts without a request, and with `--apply` it sends one `PATCH` with `state=published` for each due draft.
- Add the test `tests/test-publish-advisories.sh` with the saved draft lists of `tests/fixtures/advisories/`. A stub `gh` stands for the requests.
- Add the reusable workflow `.github/workflows/advisories.yml` with the input `tag-name` and the secret `RELEASE_APP_PRIVATE_KEY`. It mints the release App token with `permission-repository-advisories: write` only.
- Add the job `advisories` to `release-caller.yml` and to the release caller of the template. It runs after the job `release`, and after the job `publish` when the template renders one.
- Add the cases of the new job to `tests/test-repository-template.sh`, the CI steps of the new test, and the README text.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-advisories`: the reusable workflow and the rule of the script.
- `template-advisories-call`: the call in the rendered release caller.

### Modified Capabilities

None.

## Impact

- Code: `scripts/publish-advisories.sh`, `.github/workflows/advisories.yml`, `.github/workflows/release-caller.yml`, `.github/workflows/ci.yml`, `templates/repository/.github/workflows/release.yml.jinja`.
- Tests: `tests/test-publish-advisories.sh`, `tests/fixtures/advisories/`, `tests/test-repository-template.sh`.
- Documents: `README.md`, `templates/README.md`.
- A person acts after the merge (dan-petty/devops-cli#6445): the owner sets "Repository security advisories: Read and write" on the release App and approves it on the installation. GitHub has no REST endpoint for this. Then the first release runs the job. If GitHub refuses the key `repository_advisories`, the item returns with the evidence, and no token with all App permissions replaces it.

## Feasibility

- `GITHUB_TOKEN` has no permission key for repository advisories (GitHub docs, workflow syntax, `permissions`).
- The App permission "Repository security advisories" covers `GET /repos/{owner}/{repo}/security-advisories` and `PATCH /repos/{owner}/{repo}/security-advisories/{ghsa_id}` (GitHub docs, permissions required for GitHub Apps).
- `actions/create-github-app-token` v3.4.0 declares no advisory input, and actionlint 1.17.1 accepts `permission-repository-advisories` in `with`. The action forwards each `permission-*` input (gh-aw sends the same input).
- The offline checks run in this repository: `actionlint`, `zizmor --offline .github/` and `shellcheck` exit 0 on the new files.
- The live check that GitHub accepts the key waits for the first release with the permission.

## Existing Tool Considered

The alternatives check of 2026-12-04 found no action or tool that publishes a due advisory when its release ships. gh-aw makes advisory drafts only. `gh` sends each request, `jq` selects, and `sort -V` compares versions. The change builds one script (about 150 lines), its test and one workflow. The cost is about 40000 tokens and 1 day to build, and about 10000 tokens for each later fix. The change deletes no internal code.
