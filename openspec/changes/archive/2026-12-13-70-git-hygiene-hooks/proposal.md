# Proposal: #70

## Why

Issue #70: the repository template gives each managed repository a pre-commit baseline of ten hooks. The baseline has no secret scan that applies the shared private-data rules, no commit message check and no hook types for `commit-msg` and `pre-push`. No CI check runs the hooks on a pull request, and the title check needs a list of scopes and a 60 character limit. The hooks of a repository and its pull request CI are the checks on the work of an agent, so a gap in the baseline is a gap in each managed repository.

## What Changes

- `templates/repository/.pre-commit-config.yaml` becomes `.pre-commit-config.yaml.jinja`. It adds the upstream hooks `check-case-conflict`, `check-symlinks`, `destroyed-symlinks`, `check-executables-have-shebangs` and `check-shebang-scripts-are-executable`, the hook `private-data-guard` of this repository, and the upstream hooks `commitizen` and `commitizen-branch` with `--message-length-limit 72`. It sets `minimum_pre_commit_version` to 4.4.0 and `default_install_hook_types` to `pre-commit`, `commit-msg` and `pre-push`. It renders no `cz.yaml`. `.pre-commit-config.yaml` stays in `_skip_if_exists`.
- New reusable workflow `.github/workflows/pre-commit.yml` runs `pre-commit run --all-files` in the devtools image. The template renders a caller of it and a caller of `private-data.yml`. Both callers run on `pull_request` only and set a concurrency group that cancels an older run of the same pull request.
- `.github/workflows/private-data.yml` adds a step for a pull request run: `scripts/private-data-scan.sh git --log-opts=<base>..<head>` scans each new commit, because a hook that reads only staged changes finds nothing there.
- `.github/workflows/pr-title.yml` runs in the devtools image, checks out the caller and runs `cz check --allowed-prefixes --message-length-limit 72 --message "$PR_TITLE"`. It drops the required input `scopes` and the 60 character `subjectPattern`. The check name `PR title / Semantic PR title` stays. This is a breaking change: a caller that passes `scopes` fails, and a caller must grant `contents: read`. The title callers and the texts that name a list of scopes change in the same pull request.
- `release-please` stays the release tool. Commitizen only checks messages.
- The change adds spec deltas: the new capabilities `template-pre-commit-baseline`, `shared-workflow-pre-commit` and `pr-title-commitizen`, an added requirement of `shared-workflow-private-data`, and two removed requirements and one modified requirement of `pr-title-scopes`.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `template-pre-commit-baseline`
- `shared-workflow-pre-commit`
- `pr-title-commitizen`

### Modified Capabilities

- `shared-workflow-private-data`
- `pr-title-scopes`

## Impact

- A repository that calls `pr-title.yml` drops the input `scopes` and grants `contents: read` to the job. `copier update` makes both changes for a repository of the template.
- A new render of the template holds the new hooks and the two new callers. An existing repository keeps its own `.pre-commit-config.yaml`. After the release, one `devops roadmap intake` item in each existing template repository adds the new hooks and `minimum_pre_commit_version` to its own file.
- The ruleset check names stay: `PR title / Semantic PR title`.

## Feasibility

- The premise holds at `origin/main`: `templates/repository/.pre-commit-config.yaml` holds ten hooks of `pre-commit/pre-commit-hooks` and none of the new ones, and `templates/repository/.github/workflows/` holds `labels.yml.jinja`, `pr-title.yml.jinja` and `release.yml.jinja` only.
- The devtools image `1.14.0` of `ci.yml` holds `cz` 4.20.1, `pre-commit` 4.7.0 and `gitleaks`: `podman run --rm ghcr.io/dan-petty/devtools:1.13.7 cz version` prints `4.20.1`.
- The hook definitions of `commitizen-tools/commitizen` v4.20.1 set `args` that a hook of the configuration replaces, so the template repeats `--allow-abort` and `--commit-msg-file` for `commitizen` and sets the range for `commitizen-branch`.
- No open pull request covers the issue: `devops gh pr list --state open` lists one Renovate pull request.

## Existing Tool Considered

pre-commit (MIT, maintained) covers the framework, with the upstream hooks of `pre-commit/pre-commit-hooks`, the hooks of commitizen and the hook `private-data-guard` of this repository. commitizen (MIT, maintained) covers `cz check` for the title and the commit messages. The upstream `gitleaks` hook is not used: it builds from source and does not apply the shared rules. The change builds no scanner and no script for a consumer, and it deletes the list of title scopes and its texts.
