# template-pre-commit-baseline Specification

## Purpose

The pre-commit baseline that the repository template gives each new repository: the git hygiene hooks, the secret scan, the commit message check, and the hook types that one `pre-commit install` writes.

## Requirements

### Requirement: Template pre-commit baseline hooks
The template pre-commit configuration SHALL add the upstream hooks `check-case-conflict`, `check-symlinks`, `destroyed-symlinks`, `check-executables-have-shebangs` and `check-shebang-scripts-are-executable` of `pre-commit/pre-commit-hooks`, and the hook `private-data-guard`. Each added hook SHALL come from an upstream hook repository or from this repository, and the change SHALL add no custom script to a consumer.

#### Scenario: The rendered template runs the added hooks
- **WHEN** `tests/test-repository-template.sh` renders the template and runs `pre-commit run --all-files` in the render in the devtools image
- **THEN** the command exits 0, and each added hook id runs and exits 0 when it runs alone

### Requirement: The secret scan is the hook of this repository
The template configuration SHALL use the hook `private-data-guard` of this repository (`.pre-commit-hooks.yaml`) as the secret scan, at the commit of the release tag that Copier renders, and SHALL NOT use the upstream hook `gitleaks`. That hook has `language: golang`, builds from source on each machine and does not apply the shared private-data rules.

#### Scenario: The hook repository of the secret scan
- **WHEN** `tests/test-repository-template.sh` renders the template in the devtools image
- **THEN** the render lists the hook `private-data-guard` under the repository `https://github.com/dan-petty/github-workflows` with the commit that Copier renders, and lists no hook `gitleaks`

### Requirement: Pre-commit version and install hook types
The template configuration SHALL set `minimum_pre_commit_version` to `4.4.0`, the version that `private-data-guard` needs, and `default_install_hook_types` to `pre-commit`, `commit-msg` and `pre-push`.

#### Scenario: One install writes each hook type
- **WHEN** `tests/test-repository-template.sh` renders the template and runs `pre-commit install` in the render in the devtools image
- **THEN** the render holds the executable files `.git/hooks/pre-commit`, `.git/hooks/commit-msg` and `.git/hooks/pre-push`

### Requirement: Commitizen hooks check the commit message
The template configuration SHALL add the upstream hook `commitizen` for the `commit-msg` stage and the upstream hook `commitizen-branch` for the `pre-push` stage. Both hooks SHALL get `--message-length-limit 72`, because `cz check` of commitizen 4.20.1 ignores `message_length_limit` of the configuration. The hook `commitizen-branch` SHALL get `--rev-range "origin/main..$PRE_COMMIT_TO_REF"`.

#### Scenario: A non-conventional message fails the commit-msg hook
- **WHEN** `tests/test-repository-template.sh` renders the template, runs `pre-commit install` and runs `git commit` with the message `a change with no type` in the devtools image
- **THEN** `git commit` exits non-zero and names the hook `commitizen`

### Requirement: Commitizen branch hook checks the pushed commits
The hook `commitizen-branch` SHALL check each commit that a push sends at the `pre-push` stage.

#### Scenario: A branch with a bad commit fails the pre-push hook
- **WHEN** `tests/test-repository-template.sh` renders the template, runs `pre-commit install` and runs `git push` of a branch that holds a non-conventional commit in the devtools image
- **THEN** `git push` exits non-zero and names the hook `commitizen branch`

### Requirement: Commitizen accepts the default types and any scope
The template SHALL render no `cz.yaml` and no other commitizen configuration. The commitizen hooks and the title job SHALL run `cz` with no `--config`, so commitizen reads the configuration file of the repository when it has one and its own defaults when it has none.

#### Scenario: A scoped breaking change passes
- **WHEN** `tests/test-repository-template.sh` renders the template, runs `pre-commit install` and runs `git commit` with the message `feat(api)!: add the endpoint` in the devtools image
- **THEN** `git commit` exits 0, and the render holds no file `cz.yaml`, `.cz.yaml`, `cz.toml`, `.cz.toml`, `cz.json` or `.cz.json`

### Requirement: Commitizen message length limit
The commitizen hooks and the pull request title job SHALL limit the first line of a commit message or a pull request title to 72 characters with `--message-length-limit 72`.

#### Scenario: A long first line fails
- **WHEN** `tests/test-repository-template.sh` renders the template, runs `pre-commit install` and runs `git commit` with a one-line message of 73 characters in the devtools image
- **THEN** `git commit` exits non-zero and names the hook `commitizen`

### Requirement: Template keeps the pre-commit configuration of the repository
The template SHALL keep `.pre-commit-config.yaml` in `_skip_if_exists`, so `copier update` keeps the hooks of an existing repository.

#### Scenario: An extra hook survives an update
- **WHEN** `tests/test-repository-template.sh` renders a release tag, adds an extra hook to `.pre-commit-config.yaml` and runs `copier update` to the next release tag in the devtools image
- **THEN** the command exits 0 and the render still holds the extra hook

### Requirement: Commitizen only checks messages
The change SHALL use commitizen only to check commit messages and pull request titles, and release-please SHALL stay the release tool.

#### Scenario: The release workflow stays release-please
- **WHEN** `actionlint` validates the rendered `.github/workflows/release.yml` and `grep -E 'commitizen|cz ' .github/workflows/release.yml` runs in the render in the devtools image
- **THEN** `actionlint` exits 0 and the search finds no commitizen release step
