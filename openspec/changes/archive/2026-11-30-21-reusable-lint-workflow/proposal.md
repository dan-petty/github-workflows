# Proposal: the reusable workflow lint.yml

## Why
The lint of GitHub Actions workflows and shell scripts is not shared (#21). github-workflows and dan-petty/infra hold two equal copies in their `ci.yml`. dan-petty/vibes downloads actionlint with curl at a version that it writes in its workflow. dan-petty/devcontainer-features and dan-petty/homelab run only shellcheck. dan-petty/dreamscaper, dan-petty/dotfiles and one private website repository run no workflow lint.

## What Changes
- The new reusable workflow `.github/workflows/lint.yml` with the input `runs-on`. Its one job `Lint` runs actionlint, shellcheck on each `*.sh` file that git tracks and `zizmor --offline .github/` on the repository of the caller, with the linters of the `mise.lock` of its own commit.
- `ci.yml` calls it with the job `workflows` (name `Workflows`) on each event, so the check `Workflows / Lint` always reports. The job grants `contents: read`.
- `.github/actionlint.yaml` ignores the message of actionlint for `job.workflow_repository` and `job.workflow_sha` in `lint.yml`.
- The zizmor 1.33.1 pin moves from `pyproject.toml` and `uv.lock` to `mise.toml` and `mise.lock`. The job `YAML` installs zizmor with mise. The commands `.venv/bin/zizmor` become `mise exec -- zizmor`.
- README.md describes `lint.yml`, the grant that a caller must give and the new command of zizmor.
- The scenario of `template-source` that searches for a pin of this repository searches the `uses:` lines only: the header comments of the reusable workflows show a call of the repository.
- The jobs `actionlint`, `shellcheck` and `YAML` of `ci.yml` stay.

## Capabilities
- `shared-workflow-lint` (new): the job, its linters and their versions, and the grant of the caller.
- `reusable-workflow-runner` (modified): `lint.yml` takes the input `runs-on`.
- `template-source` (modified): the commands of one scenario.
- `template-workflow-pins` (modified): the zizmor command of one scenario.

## Impact
- A new workflow that no caller must use, so the change is not breaking, and its type is `feat`. A caller pins it at the first release that holds it.
- This repository gets one more check, `Workflows / Lint`, which no ruleset requires.
- A local run uses `mise exec -- zizmor`. `uv sync --frozen` removes zizmor from `.venv`.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30.
- super-linter v9.0.0 is a Docker container action (`runs.using: docker` in its `action.yml`). A self-hosted runner must have Docker for such an action ([GitHub docs](https://docs.github.com/en/actions/concepts/workflows-and-actions/custom-actions)), and Actions Runner Controller runs it only with a `containerMode` ([GitHub docs](https://docs.github.com/en/actions/how-tos/manage-runners/use-actions-runner-controller/deploy-runner-scale-sets)). The runner scale set `runner-homelab` (`k8s/arc-runners/values.yaml` of the private repository dan-petty/homelab) sets no `containerMode`, and runs each job with gVisor, no Docker and no privilege escalation. So that runner cannot run super-linter.
- GitHub passes the permissions of a caller to a called workflow, which can only reduce them ([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#supported-keywords-for-jobs-that-call-a-reusable-workflow)). `ci.yml` sets `permissions: {}`. actionlint 1.7.12 exits 0 on a caller with no grant. On the pull request of this change, the CI run 46460333240 of a commit with no grant ended with `startup_failure`.
- actionlint 1.7.12 reports `property "workflow_sha" is not defined` for `lint.yml` without the ignore entry.
- actionlint 1.7.12 exits 1 on a job with `runs-on: ubuntu-26.04` in a repository with no config file, and exits 0 with `-ignore 'label "ubuntu-26.04" is unknown'`.
- mise 2026.11.15: below a `mise.toml` that pins shellcheck 0.10.0 and actionlint 1.7.7 with no lock file, `mise install --locked actionlint shellcheck zizmor` and `mise bin-paths` in the folder with the files of this repository give the versions of this repository.

## Existing Tool Considered
No open tool that was found gives one reusable lint job for these repositories with a runner that has no Docker.
- [super-linter](https://github.com/super-linter/super-linter) v9.0.0 runs the same three linters, but it is a container action ("Feasibility"), and its image pins the linters, not `mise.lock`.
- [MegaLinter](https://github.com/oxsecurity/megalinter) v10.2.0 and [reviewdog/action-actionlint](https://github.com/reviewdog/action-actionlint) v1.84.1 are also container actions.
- [zizmor-action](https://github.com/zizmorcore/zizmor-action) v0.9.2 runs zizmor only. [raven-actions/actionlint](https://github.com/raven-actions/actionlint) v2.2.0 runs actionlint only, with shellcheck on `run` steps. A workflow of such actions is still a workflow of this repository, with versions outside `mise.lock`.
- [trunk-action](https://github.com/trunk-io/trunk-action) runs the Trunk CLI, which is [closed source](https://docs.trunk.io/code-quality/licensing), and each repository holds its own tool pins.

Cost to build: approximately 60 lines of YAML and 45 lines of comments in one workflow file, in the form of the jobs of `ci.yml` and of `pr-title.yml`; approximately 40,000 tokens and 1 hour. Cost to keep: Renovate updates the three tools in `mise.toml`, and the option `-ignore` goes when actionlint knows `ubuntu-26.04`.

Code that this change deletes: the zizmor pin of `pyproject.toml` and its entry in `uv.lock`.
