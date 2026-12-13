# Design

## Decisions

- **pre-commit with upstream hooks.** `pre-commit/pre-commit-hooks` at v6.0.0, the revision that this repository uses, gives the five added hygiene hooks. Renovate moves the revision in a repository.
- **`private-data-guard` is the secret scan.** The template config uses the hook of this repository at the commit that Copier renders, with the tag in a comment (`rev: <sha> # frozen: <tag>`), as the callers of the reusable workflows are pinned. The file is therefore `.pre-commit-config.yaml.jinja`. The hook needs pre-commit 4.4.0, so `minimum_pre_commit_version` is 4.4.0.
- **One install writes three hook types.** `default_install_hook_types` lists `pre-commit`, `commit-msg` and `pre-push`.
- **Commitizen hooks repeat the default arguments.** A hook `args` of a configuration replaces the `args` of the hook definition. So `commitizen` gets `--allow-abort --message-length-limit 72 --commit-msg-file` (the file name that pre-commit appends must follow `--commit-msg-file`), and `commitizen-branch` gets `--rev-range "origin/main..$PRE_COMMIT_TO_REF" --message-length-limit 72`. `cz check` of commitizen 4.20.1 ignores `message_length_limit` of a configuration file, so the flag is necessary.
- **No `cz.yaml`.** commitizen reads the first configuration file that it finds. A rendered `cz.yaml` would replace the `[tool.commitizen]` table of dan-petty/devops-cli. The hooks and the title job run `cz` with no `--config`, so a repository keeps its own table, and a repository with no table gets the commitizen defaults: the conventional types and any scope.
- **The title job runs `cz check` in the devtools image.** It checks out the caller, so `cz` finds the configuration of the caller. It reads the title from the event through the environment variable `PR_TITLE`, as devops-cli does. It needs `contents: read` instead of `pull-requests: read`. The job name stays `Semantic PR title`.
- **`pre-commit.yml` is a reusable workflow of its own.** `lint.yml` runs actionlint, shellcheck and zizmor, and keeps that scope. The new job runs the same hooks that a person and an agent run. It sets `GIT_CONFIG_*` for the `safe.directory` of the container, as `private-data.yml` does.
- **`private-data.yml` scans the range of a pull request.** On `pull_request` the job fetches the full history and runs `scripts/private-data-scan.sh git --log-opts=<base>..<head>` next to the scan of the files. The two SHAs come from the event through environment variables.
- **The test proves the hooks in a git repository of the render.** `tests/test-repository-template.sh` copies a render, points the hook repository URL of this repository at the local checkout, installs the three hook types and commits and pushes with good and bad messages. The title command is read from the workflow with `yq` and run with sample titles.
- **Concurrency only on the new callers.** The group `${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}` cancels an older hook or secret run of a pull request. The title caller keeps no group (`pr-title-runs`).

## Rejected alternatives

- **The upstream `gitleaks` hook.** It has `language: golang`, builds from source on each machine and does not apply the shared private-data rules.
- **A rendered `cz.yaml`.** With both files, `cz check` of commitizen 4.20.1 prints `Multiple config files detected` and uses `cz.yaml`, which replaces the table of devops-cli.
- **`cz --config cz.yaml check` in the title job.** The command fails when the file is missing.
- **The staged-changes hook alone in CI.** A pull request run has no staged change, so it finds nothing.
- **Run the hooks in `lint.yml`.** It would mix the scope of the hooks with the three linters.
- **Commitizen for releases.** `cz bump` would replace release-please. Commitizen only checks messages.
