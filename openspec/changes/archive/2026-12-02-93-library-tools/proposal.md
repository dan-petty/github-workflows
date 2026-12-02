# Proposal: install the tools of the reusable workflows from the library

## Why
`opentofu.yml`, `ansible.yml` and the job `Repository checks` of `k8s-validate.yml` install their tools from the `mise.toml` and `mise.lock` of the caller. So each caller keeps both files, and Renovate opens a pull request in each caller for uv, OpenTofu, tflint and trivy (#93). `lint.yml`, `private-data.yml` and the job `Validate` already install from the files of the commit of the workflow (`job.workflow_sha`), so a caller needs no mise file and gets the tool versions of its release tag.

## What Changes
- The three jobs check out `mise.toml` and `mise.lock` of `job.workflow_repository` at `job.workflow_sha` into `.workflow-source`, set `MISE_CEILING_PATHS` to the workspace, and run `mise install --locked` and `mise bin-paths` in `.workflow-source`, as `lint.yml` does.
- The input `tools` of `k8s-validate.yml` names tools of the `mise.toml` of this repository.
- The fixture `tests/fixtures/repository-checks/` loses its `mise.toml` and `mise.lock`, and `check-tool` tests `jq` of the root `mise.toml`.
- `.github/renovate.json` gives OpenTofu and tflint the prefix `fix(deps)`, as the other tools that a workflow installs, so a new version makes a release.
- The README, the headers of the workflows, the header of `mise.toml` and the specs no longer say that a workflow reads the mise files of the caller.

## Capabilities
- `shared-workflow-ansible`, `shared-workflow-opentofu` and `shared-workflow-k8s-validate` (modified requirements).

## Impact
- No input changes its name or type. A caller that keeps a `mise.toml` for local use loses nothing; the workflows ignore it. A caller of the input `tools` that names a tool that this `mise.toml` lacks fails at the install. The change is `fix`.
- After the release, a caller deletes its `mise.toml` and `mise.lock` when nothing else uses them, and Renovate stops its tool pull requests there.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-02: `lint.yml` and the job `Validate` run this install pattern on the runner. The three jobs need no more than the steps of `lint.yml`. The job `Repository checks` runs its install before the step that removes `.workflow-source`.

## Existing Tool Considered
[mise](https://mise.jdx.dev/) with `mise.lock` and `jdx/mise-action` install the tools, as in `lint.yml`. The change builds no new tool, script or action, and deletes two fixture files and the text that names the files of the caller.
