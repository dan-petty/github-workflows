# Design

## Decisions
- **The job sets `MISE_CEILING_PATHS` to the workspace for all its steps.** The cause is that mise searches the checkout of the caller. One variable of the job covers the action, the install step and a mise shim that a later step can run. mise still reads `.workflow-source/mise.toml`, which is below the ceiling. This replaces the decision of the change `21-reusable-lint-workflow` to set no ceiling: that decision looked only at the versions that a `mise.toml` of the caller selects, and a `.miserc.toml` of the caller also changes them.
- **`jdx/mise-action` gets `env: false`.** The job takes only the mise program from the action. With the default, the action exports the variables and PATH entries of `mise env` to each later step, also those of a config of the runner.
- **README.md tells the caller to ignore `self-repository`.** The finding is about a file of the caller, and the caller decides on it in its own `.github/zizmor.yml`.

## Rejected alternatives
- **The variable on the two steps that run mise only.** A later step that runs mise, such as through a shim on PATH, then searches the checkout of the caller again.
- **`MISE_IGNORED_CONFIG_PATHS` at the workspace, or `MISE_NO_CONFIG`.** With mise 2026.11.16, each also ignores `.workflow-source/mise.toml`: `mise bin-paths actionlint shellcheck zizmor` prints nothing.
- **`working_directory: .workflow-source` on the action.** mise also searches the parent folders, so it still reads the config of the caller.
- **Check out the caller after the install of the linters.** A self-hosted runner can keep the workspace of an earlier job, with the config of the caller in it.
- **A zizmor config of this repository that ignores `self-repository`, passed with `--config`.** zizmor 1.33.1 then loads that file only, not the config file of the caller.
