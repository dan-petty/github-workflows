# Design

## Decisions
- **uv comes from the `mise.lock` of the caller.** The caller keeps uv at one version for the job and for a local run, with a checksum, and mise is the tool that the other jobs of the callers use. mise reads the config of the caller on purpose, unlike `lint.yml`, whose tools are the ones of this repository. The `mise.toml` of a caller names `uv`.
- **The Python tools come from `uv sync --locked`.** The package manager reads `uv.lock` and refuses a stale lock. The workflow holds no version of ansible-core or ansible-lint.
- **A make target of the caller replaces a step.** `setup-target` replaces the install, `check-targets` replaces ansible-lint. The caller keeps its wrappers, for example a lint script that filters known messages. The workflow adds no input for each option of a tool.
- **`lint-directory` is an input of its own.** The `.ansible-lint` file of infra is in the folder of the collection, and ansible-lint finds its config from the folder where it runs. The default is the working directory.
- **`working-directory` is the folder of `pyproject.toml` and `uv.lock`,** and the job runs each command in it by `defaults.run`. A caller with the project in the root passes nothing.
- **The job puts `.venv/bin` on `PATH`.** A test script and a make target then find ansible with no wrapper.
- **The job runs no shellcheck.** A caller that runs `shellcheck` on its scripts needs no step here. `lint.yml` runs the same shellcheck version on the same files and on each other tracked `*.sh` file, so a second run here would cost a job minute for no new finding.
- **The self-call runs two jobs on one fixture.** One job covers the default path (ansible-lint, build, script), the other the make path. Both paths are in use by a caller, and a single call cannot run both.
- **No `job.workflow_sha` checkout.** The job reads no file of this repository, so it needs no second checkout and no ignore in `.github/actionlint.yaml`.

## Rejected alternatives
- **`astral-sh/setup-uv` with a version input.** Each caller would keep a version literal that no lock file or Renovate manager of the caller tracks as a tool, and the job would call a second external action.
- **The uv of `mise.lock` of this repository.** A caller would then run a uv that its own lock files do not name, and a uv update would need a release of this repository. The caller keeps the version that it tests locally.
- **`uv sync --frozen`.** It installs a stale lock with no error. infra passes `--locked` on the same checkout, and so does the second caller (run on 2026-12-01).
- **Input `lint-command`.** A free command copies caller logic into the call. A make target or a script is the same power with a name that the caller owns.
- **A `shellcheck` input.** `lint.yml` covers it (see Decisions).
