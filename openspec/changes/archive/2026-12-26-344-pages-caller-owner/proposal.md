# Proposal

## Why

Issue #344: the repository template renders `.github/workflows/pages.yml` with the commit of its release tag, but the package rule of `renovate/base.json` that leaves the rendered callers to the copier update does not name the file. Renovate moves the pin too, and the next `copier update` gives a conflict in that line.

## What Changes

- `renovate/base.json`: the rule names `.github/workflows/pages.yml`.
- `tests/test-renovate-presets.sh`: the list of the rule must equal the callers in `templates/repository/`. The test had its own list, so a new caller of the template did not fail it.
- `README.md`, `renovate/README.md` and `templates/README.md` name each rendered caller. `renovate/README.md` tells how a repository with its own file of such a name keeps the updates of its pin.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `template-workflow-pins`: a requirement for the owner of the pin of each rendered caller.

## Impact

- danielpetty.com, devcontainer-features and resume render `pages.yml` (`pages_workflow: true`): the copier update alone moves the pin.
- devops-cli, dotfiles, dreamscaper and infra hold their own `pages.yml`: from the merge, no manager moves the pin of the file until the repository takes the answer or sets the exception of `renovate/README.md`. The pin stays valid.

## Feasibility

- On 2026-12-26, a `copier update` of danielpetty.com and devcontainer-features (Copier 9.19.1) from v0.22.14 to an empty commit after v0.27.1 gave a conflict in `pages.yml` only.
- The rule already works for its five files: in each repository their pins stand at `_commit` of `.copier-answers.yml`, and the pin of `pages.yml` stands at v0.27.1.

## Existing Tool Considered

Renovate has the setting: `enabled` with `matchFileNames`. The change adds one entry and writes no code.
