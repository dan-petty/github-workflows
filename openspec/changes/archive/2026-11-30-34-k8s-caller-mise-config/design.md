# Design

## Decisions
- **The job sets `MISE_CEILING_PATHS` to the workspace for all its steps, as the job of `lint.yml` does.** The cause is that mise searches the checkout of the caller. One variable of the job covers the action, the install step and a mise shim that a later step can run. mise still reads `.workflow-source/mise.toml`, which is below the ceiling.
- **`jdx/mise-action` gets `env: false`.** The job takes only the mise program from the action. With the default, the action exports the variables and PATH entries of `mise env` to each later step, also those of a config of the runner.

## Rejected alternatives
- **`env: false` with no ceiling.** The action runs `mise ls` with each value of `env`. In the replay, a caller `min_version = "2027.1.0"` still failed the action step and the install step.
- **The ceiling with `env: true`.** In the replay, a global mise config of the runner that sets `KUSTOMIZE_ROOTS` to an empty value made the job pass with no run of `kustomize build`.
- **The variable on the two steps that run mise only.** The action puts the mise shims folder on PATH. With mise 2026.11.16, a shim that runs at the root of the caller checkout with no ceiling installed the tool version of the caller.
- **`MISE_IGNORED_CONFIG_PATHS` at the workspace, or `MISE_NO_CONFIG`.** With mise 2026.11.16, each also ignores `.workflow-source/mise.toml`: `mise bin-paths` there prints nothing.
- **`working_directory: .workflow-source` on the action.** mise also searches the parent folders: with no ceiling, `mise install --locked` in `.workflow-source` exits 1 on a `min_version` of the caller.
