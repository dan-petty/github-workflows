# Proposal: share the Ansible checks as a reusable workflow

## Why
dan-petty/infra (job `ansible` of `ci.yml`) and a private repository of dan-petty run the same Ansible checks in a job of their own (#80). Each job calls the external actions `actions/checkout`, `jdx/mise-action` or `astral-sh/setup-uv`, and sets up the Python tools of its `uv.lock`, runs ansible-lint, and checks the syntax of the playbooks. The owner rule is that a workflow that calls an external action lives in this repository, as a real reusable workflow with inputs, even when one repository calls it.

## What Changes
- The new reusable workflow `ansible.yml` has one job `Ansible`. It checks out the caller, installs the mise program at a version that this repository pins, installs uv at the version and checksum of the `mise.lock` of the caller, and installs the Python tools with `uv sync --locked` or with a make target of the caller.
- Inputs choose the work: `check-targets` (make targets, else ansible-lint in `lint-directory`), `collection-directory` (build the collection and check the archive), `test-script`, `setup-target`, `working-directory` and `runs-on`. The workflow holds no tool version and no caller logic.
- The fixture `tests/fixtures/ansible/` holds a small collection, a `pyproject.toml` with its `uv.lock`, a test script and a Makefile. `ci.yml` calls the workflow twice on it, once with the default checks, the build and the script, and once with make targets, and adds both jobs to the filters and the gate.
- README.md describes the workflow, its inputs and the two check commands.
- No tool is added to `mise.toml` or to the Renovate rule: the tools of a caller come from its own `mise.lock` and `uv.lock`, and the workflow installs no tool of this repository.

## Capabilities
- `shared-workflow-ansible` (new): the job, the inputs and the source of the tool versions.
- `reusable-workflow-runner` (modified): `ansible.yml` takes the input `runs-on` and keeps the default runner.

## Impact
- No current caller changes behavior, so the change is not breaking, and its type is `feat`.
- dan-petty/infra replaces its job `ansible` with one call after the release. The required check `CI gate` is unchanged. The job reports `Ansible / Ansible` in place of `Ansible`, and no ruleset or file requires the old name.
- The private repository replaces its job with the call and a call of `lint.yml`, and adds `uv` to its `mise.toml` and `mise.lock`. Its shellcheck step is covered by `lint.yml`.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01 with the commands of the job, run on the fixture and on checkouts of dan-petty/infra and of the private repository, with the `mise` 2026.12.0 and `uv` 0.13.10 and 0.13.11 of their lock files.
- infra at `main`: `uv sync --locked`, `ansible-lint` in `ansible`, `ansible-galaxy collection build ansible` and `tests/test-ansible-collection.sh` exit 0 (40 of 40 cases).
- The private repository at `main`, with `uv` added to its `mise.toml` and `mise.lock`: its make targets for the install, the syntax check and ansible-lint exit 0. Without `uv` in its `mise.toml`, `mise install --locked uv` fails with a clear message.
- The shellcheck step of the private repository runs on the files that `git ls-files '*.sh'` lists, and shellcheck 0.11.0 of `mise.lock` of this repository exits 0 on them. So the shared `lint.yml` covers the step.
- A lint violation, a failed test script and a missing archive each make the job commands exit non-zero.
- GitHub documents `jobs.<job_id>.defaults.run.working-directory` with the `inputs` context, and a called workflow keeps its own `env`.

## Existing Tool Considered
[ansible-lint](https://github.com/ansible/ansible-lint) and `ansible-galaxy` do the checks, [uv](https://github.com/astral-sh/uv) installs them from `uv.lock`, and [mise](https://mise.jdx.dev) installs uv from `mise.lock`. [astral-sh/setup-uv](https://github.com/astral-sh/setup-uv) takes the uv version as an input, so each caller would keep a version literal. The change builds no tool: the job is about 70 lines of steps, and it deletes the two jobs of the callers, about 60 lines in each caller.
