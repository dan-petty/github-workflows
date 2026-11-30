# Proposal: keep the caller mise config out of K8s Validate

## Why
The job `Validate` of `k8s-validate.yml` loads the mise config of the caller (#34). `jdx/mise-action` runs mise at the root of the caller checkout and trusts that folder, and the install step runs mise below it. So a mise config of the caller can fail the job, change the tools that the job installs, or set a variable of a check step. Such a variable replaces an input of the workflow: a root config that sets `KUSTOMIZE_ROOTS`, `HELM_CHARTS` and `PROMTOOL_RULES` to empty values makes the job pass with no manifest checked. README.md tells that a caller gets the tool versions of its tag.

## What Changes
- The job `validate` sets `MISE_CEILING_PATHS` to the workspace, so mise searches for no config file of the caller.
- `jdx/mise-action` gets `env: false`, so the action exports no variable and no PATH entry of a mise config.
- README.md and the header comment of the workflow tell that the job reads no mise config of the caller.

## Capabilities
- `shared-workflow-k8s-validate` (new): the requirement "The job reads no mise config of the caller".

## Impact
- A caller changes no workflow and no input, so the change is not breaking, and its type is `fix`.
- A variable of a mise config of a caller or of its runner reaches no step of the job. The inputs of the workflow still apply.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30.
- The log of the job `K8s run / Validate` of the run 46513017555 of `main` (2524bb4): `jdx/mise-action` sets `MISE_TRUSTED_CONFIG_PATHS` to the workspace, `mise ls` lists the tools of the root `mise.toml` of the checkout, and `mise env --json` runs.
- `jdx/mise-action` at 3277a0f (v5.4.0), `src/index.ts`: the action runs `mise ls` with each value of `env`. With `env: true`, the default, it also runs `mise env` and exports each variable that it prints.
- actions/runner v2.338.2, `FileCommandManager.cs` and `JobExtension.cs`: a variable of `GITHUB_ENV` goes into the table that holds the variables of the job, so it replaces them in each later step.
- A replay of the job on a Linux host: the action at 3277a0f with Node 24, which downloads and verifies mise 2026.11.16, then the script of each `run` step with the variables of `GITHUB_ENV` and `GITHUB_PATH`. The caller is a copy of this repository at 2524bb4.

| Mise config added to the caller or the runner | Job of 2524bb4 | Job with the change |
| --- | --- | --- |
| None | Passes | Passes |
| Caller: `min_version = "2027.1.0"` | The action step and the install step exit 1 | Passes |
| Caller: a required `[env]` variable | The action step and the install step exit 1 | Passes |
| Caller: `[env]` sets the three path variables to empty values, and a Kustomize root holds an invalid ConfigMap | Passes, and renders no manifest | `Run kubeconform` fails on the ConfigMap |
| Caller: `.miserc.toml` with `override_config_filenames` | The install step reads the tool file of the caller and exits 1 | Passes |
| Caller: in one commit, `min_version`, a required variable, an empty `KUSTOMIZE_ROOTS`, a `.miserc.toml` and a `.tool-versions` | The action step and the install step exit 1 | Passes |

With the change, each run shows no tool in the output of `mise ls` and no run of `mise env`, and the tool folders on PATH have the versions of the `mise.lock` of this repository.

## Existing Tool Considered
mise has the setting [`MISE_CEILING_PATHS`](https://mise.jdx.dev/configuration/settings.html#ceiling_paths), and `jdx/mise-action` has the input `env`. The change builds no code and deletes none.
