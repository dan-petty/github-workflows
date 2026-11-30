# Design

## Decisions
- **One job with one step for each linter.** A caller gets one check, `<job> / Lint`, which a ruleset can require, and one runner start. A failed linter stops the later steps.
- **The linters come from the `mise.toml` and `mise.lock` of the called commit.** `pr-title.yml` and `k8s-validate.yml` already use this form: `mise install --locked` in `.workflow-source`, then `mise bin-paths` on `GITHUB_PATH`. A caller that pins the commit of a release gets its linter versions.
- **The job sets no `MISE_CEILING_PATHS`.** The `mise.toml` of `.workflow-source` has priority over the `mise.toml` of the caller for each of the three tools (proposal, "Feasibility").
- **actionlint gets `-ignore` for the label `ubuntu-26.04`.** A caller needs no config file for the hosted runner that this repository uses, and its own `.github/actionlint.yaml` still applies. The option goes with rhysd/actionlint#723.
- **The shellcheck step uses `shell: bash`.** This shell sets `pipefail`, so a failure of `git ls-files` fails the step. The default shell of a `run` step does not set it. `xargs -r` runs no shellcheck in a repository with no `*.sh` file.
- **zizmor checks `.github/`.** This covers the workflows, the local actions of that folder and the Dependabot config.
- **The only input is `runs-on`.** Each linter reads the config file of the caller, so no caller needs an input for one.
- **The job `workflows` of `ci.yml` has no condition.** The check keeps the name `Workflows / Lint` on each run. A call that a condition can skip needs a second job that reports one name (`ci-check-names`).

## Rejected alternatives
- **super-linter, MegaLinter or reviewdog/action-actionlint.** Each is a Docker container action, which the runner of dan-petty/homelab cannot run.
- **A reusable workflow of one action for each linter**, such as raven-actions/actionlint and zizmor-action. Each action selects the tool version by its own rules, so Renovate and `mise.lock` do not hold the three versions in one place.
- **An actionlint config file of this repository, passed with `-config-file`.** It replaces the config file of the caller, which holds the labels and the ignores of the caller.
- **An input for the paths of the linters.** No repository of the list in the proposal needs it.
- **Delete the jobs `actionlint` and `shellcheck` of `ci.yml` now.** The live ruleset `main` requires both checks.
