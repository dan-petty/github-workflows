# Proposal

## Why

Issue #152: zizmor 1.33.1 asks for the form `uses: $/...` for a call of a workflow of the same repository (rule `self-repository`). GitHub supports the form. This repository keeps `uses: ./...` and ignores the rule, because actionlint 1.7.12 refuses the form (rhysd/actionlint#711). That reason is stale: the devtools image holds actionlint 1.17.1, which checks the form.

## What Changes

- Change each local call of `.github/workflows/` in `ci.yml`, `pr-title-caller.yml` and `release-caller.yml` to `uses: $/.github/workflows/<workflow>.yml`.
- Delete the rule `self-repository` of `.github/zizmor.yml`.
- Change the call of `publish.yml` in `templates/repository/.github/workflows/release.yml.jinja` to the form `$/`, with no ignore comment. Change the expected job of `tests/test-repository-template.sh`.
- Change AGENTS.md rule 6, `README.md` and the living specs that quote the form `./.github/workflows/`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `template-source`: the call form, and the new requirement that the zizmor settings hold no ignore.
- `pr-title-scopes`, `reusable-workflow-runner`, `shared-workflow-ansible`, `shared-workflow-changes`, `shared-workflow-k8s-validate`, `shared-workflow-lint`, `shared-workflow-opentofu`, `shared-workflow-private-data`, `template-publish-call`: the call form in the text of a scenario.

## Impact

- Code: `.github/workflows/ci.yml`, `.github/workflows/pr-title-caller.yml`, `.github/workflows/release-caller.yml`, `.github/zizmor.yml`, `templates/repository/.github/workflows/release.yml.jinja`, `tests/test-repository-template.sh`.
- Documents: `AGENTS.md`, `README.md`, the specs above.

## Feasibility

- actionlint 1.17.1 (kjanat/actionlint, the devtools image) checked a scratch caller with `uses: $/.github/workflows/called.yml` on 2026-12-03. It reported an unknown input of the call, so it knows the form and checks the call.
- zizmor 1.33.1 `--offline` reports no finding on the same scratch caller.
- GitHub supports the form since 2026-07-30 (GitHub changelog, "Reference same-repository actions with self-repository syntax").

## Existing Tool Considered

actionlint 1.17.1 and zizmor 1.33.1 of the devtools image, and the native `$/` syntax of GitHub. The change builds no code. It deletes the ignore of the rule `self-repository` in `.github/zizmor.yml` and the ignore comment of the template.
