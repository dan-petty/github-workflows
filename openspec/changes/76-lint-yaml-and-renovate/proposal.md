# Proposal: lint YAML and the Renovate config in lint.yml

## Why
`lint.yml` checks workflows and shell scripts only (#76). This repository and dan-petty/infra each run yamllint in a CI job of their own. The config validator of Renovate runs only in the template test, at a version that the test script names and that a custom manager of Renovate updates. No other repository validates its Renovate config.

## What Changes
- `lint.yml` runs `yamllint --strict` on the tracked YAML files of a caller that keeps a yamllint config file at its root.
- `lint.yml` runs `renovate-config-validator --strict` on a caller that keeps a Renovate config file at a default location of Renovate.
- yamllint comes from the new dependency group `lint` of `uv.lock`, uv and Node from `mise.lock`, and Renovate from the new `package-lock.json`.
- The template test runs the validator of `package-lock.json` and reads the release-please schemas of its package. The two version variables of the script and the custom manager of `.github/renovate.json` go.
- Renovate releases an update of uv, Node, yamllint and Renovate as `fix(deps)`, because a caller now runs them.
- `ci.yml` deletes its job `yaml`, which the shared lint replaces, and installs the npm packages in its job `template`.

## Capabilities
- `shared-workflow-lint` (modified): two new requirements, and the sources of the tool versions.
- `template-source` (modified): the updates that make a release.

## Impact
- A caller changes no workflow and no input, so the change is not breaking, and its type is `feat`.
- A caller with a yamllint config or a Renovate config gets a new check from its next release of `lint.yml`. A caller without the file gets none. On 2026-12-01 each caller passes both checks on its `main` (see Feasibility).
- The step of the validator installs about 360 MB of npm packages. It took 76 s to 121 s in the callers of one workstation, and 229 s in one run of this repository there.
- npm runs no install script, so the validator warns that it checks regular expressions without RE2, as the template test does today.
- A self-hosted runner needs HTTPS access to nodejs.org, the npm registry and PyPI too.
- dan-petty/infra can then delete the yamllint step of its CI. That change is one of dan-petty/infra.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01.
- renovate 45.6.3, `config-validator.js`: with no file argument it validates each file of the default locations, and the key `renovate` of `package.json`, as a repository config, and `config.js` as a global config. With `--strict`, a config that needs a migration fails. A config with `autodiscover` exits 1.
- yamllint 1.38.0, `linter.py`: it applies the `ignore` of the config to a file that the command names.
- uv 0.13.10: `uv sync --project .workflow-source --frozen --only-group lint` installs the locked yamllint below a folder with another `.python-version` and `uv.toml`. A caller whose uv workspace has the member pattern `*` or `.*` is the one case that it does not cover.
- npm: with `--prefix .workflow-source`, npm does not read the `.npmrc` of the folder above.
- release-please 17.11.2: the schemas of the npm package equal those of the tag `v17.11.2`.
- Renovate 45.6.3, `manager/pep621/schema.ts`: a dependency group skips an entry that is no PEP 508 text, such as `include-group`.
- actions/runner, `hashFiles.ts`, and actions/toolkit: the globber of `hashFiles` matches hidden files.
- The run commands of `lint.yml` on `main` of each caller, with each condition of a step read as a list of files:

| Caller at its commit | actionlint, shellcheck, zizmor | yamllint | Renovate validator |
| --- | --- | --- | --- |
| dan-petty/devcontainer-features d3f2597 | pass | skipped | pass |
| dan-petty/dotfiles 03da316 | pass | skipped | pass |
| dan-petty/dreamscaper 5428b0d | pass | skipped | pass |
| dan-petty/infra 862dbcc | pass | pass | pass |
| dan-petty/vibes 219e551 | pass | skipped | pass |
| this repository | pass | pass | pass |

## Existing Tool Considered
[yamllint](https://github.com/adrienverge/yamllint) and [renovate-config-validator](https://docs.renovatebot.com/config-validation/) are the tools. uv and npm install them from their lock files. The change builds no code. It deletes the custom manager, the two version variables of the template test and the job `yaml` of `ci.yml`.
