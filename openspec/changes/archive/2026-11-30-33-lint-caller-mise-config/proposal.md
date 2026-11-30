# Proposal: keep the caller mise config out of the job Lint

## Why
The job `Lint` of `lint.yml` loads the mise config of the caller (#33). `jdx/mise-action` runs mise at the root of the caller checkout and trusts that folder, and the install step runs mise below it. So a mise config of the caller can fail the job, change the tools that the job installs, or set a variable that changes the result of a linter. README.md names neither tar nor curl or wget for a self-hosted runner, and does not tell how a caller with a local call passes zizmor.

## What Changes
- The job `lint` sets `MISE_CEILING_PATHS` to the workspace, so mise searches for no config file of the caller.
- `jdx/mise-action` gets `env: false`, so the action exports no variable and no PATH entry of a mise config.
- README.md tells that the job reads no mise config of the caller, names tar and curl or wget for a self-hosted runner, and tells how a caller with a local call ignores the zizmor rule `self-repository`.

## Capabilities
- `shared-workflow-lint` (modified): the new requirement "The job reads no mise config of the caller".

## Impact
- A caller changes no workflow, so the change is not breaking, and its type is `fix`.
- A variable of a mise config of a caller, such as `SHELLCHECK_OPTS`, reaches no step of the job. The config file of each linter still applies.
- The job `Validate` of `k8s-validate.yml` has the same cause. It is the item #34.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30.
- `jdx/mise-action` at 3277a0f (v5.4.0), `src/index.ts`: with `install: false` the action runs `mise ls` in the workspace. With `env: true`, the default, it also runs `mise env` and exports the result. It sets `MISE_TRUSTED_CONFIG_PATHS` to the workspace for the later steps. `export_path` acts only in that export.
- The log of the job `Workflows / Lint` of the run 46461702634 of `main` shows `mise ls`, `mise env --json` and the variable.
- mise 2026.11.16, `src/config/miserc.rs` and `src/config/mod.rs`: the search for `.miserc.toml` and for config files stops at a folder of `MISE_CEILING_PATHS`.
- actions/runner v2.329.0, `JobExtension.cs`: the runner sets `github.workspace` before it reads the variables of a job.
- A replay of the mise commands of the job with mise 2026.11.16 (checksum verified) and the `mise.toml` and `mise.lock` of this repository below a test caller:

| File of the caller | With no ceiling | With the ceiling at the caller root |
| --- | --- | --- |
| `min_version = "2027.1.0"`, or a required `[env]` variable | `mise ls`, `mise env` and `mise install --locked` exit 1 | The linters of this repository install |
| `[env] SHELLCHECK_OPTS = "-e SC2086"` | shellcheck passes a script with SC2086 | shellcheck reports SC2086 |
| An `[env]` template that reads `MISE_GITHUB_TOKEN` | The output of `mise env` holds the dummy token | The linters of this repository install |
| `.miserc.toml` with `override_config_filenames` | The install uses the tool file of the caller and fails | The linters of this repository install |

- zizmor 1.33.1 `--offline` exits 12 with `self-repository` on `uses: ./...` of an action and of a reusable workflow, and exits 0 with an ignore of the rule in `.github/zizmor.yml`. actionlint 1.7.12 refuses `uses: $/...` of both.
- `jdx/mise-action` at 3277a0f needs curl or wget, and tar, to download and unpack mise.

## Existing Tool Considered
mise has the setting [`MISE_CEILING_PATHS`](https://mise.jdx.dev/configuration/settings.html#ceiling_paths), and `jdx/mise-action` has the input `env`. The change builds no code and deletes none.
