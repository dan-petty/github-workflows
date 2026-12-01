# Design

## Decisions
- **The config file of the caller turns each new check on.** `hashFiles` in the condition of the step lists the config files of yamllint and the default locations of Renovate, so a caller with no such file runs no new step and downloads no package.
- **yamllint checks the files that git tracks,** as the shellcheck step does. The checkout of the workflow in `.workflow-source` holds a virtual environment and npm packages, which `yamllint .` also reads. yamllint 1.38.0 applies the `ignore` of the config to a file that the command names.
- **The validator gets no file argument.** It then reads each default location itself and checks it as a repository config, so no step names a file twice, and a global option fails.
- **`--strict` for both tools.** The library and dan-petty/infra run `yamllint --strict` today, and the template test runs the validator with `--strict`.
- **Each tool comes from a standard manifest.** uv and Node from `mise.lock`, yamllint from the group `lint` of `uv.lock`, so the job installs no other Python tool, and Renovate from `package-lock.json`, so the validator and each of its dependencies has a checksum.
- **npm runs no install script,** as the template test does today. The native module `re2` is then missing, and the validator warns and checks regular expressions with the engine of Node.
- **release-please moves to `package.json` too.** Its package holds the two schemas that the template test downloads today, with the same content at 17.11.2. The custom manager then has no match left and goes.
- **The job `yaml` of `ci.yml` goes,** because the job `workflows` runs yamllint on this repository.

## Rejected alternatives
- **The image `renovate/renovate`, or a third-party action.** The job needs no Docker, and an action selects the Renovate version itself.
- **`npm:renovate` in `mise.toml`.** mise keeps the lock of its npm dependencies in `.mise/locks`, and no check showed that Renovate updates it. `package-lock.json` is the manifest that the npm manager updates.
- **`npx renovate@<version>` or `uvx yamllint@<version>` in the step.** A script then holds a version, which only a custom manager updates.
- **`yamllint --strict .` with an `ignore` for the checkout of the workflow.** The config belongs to the caller, and the command line of yamllint adds no `ignore`.
- **The steps run with no condition.** The validator then installs about 360 MB in a repository with no Renovate config.
- **An input that turns each check on.** Each current caller would need a change, and the config file already states the choice.
