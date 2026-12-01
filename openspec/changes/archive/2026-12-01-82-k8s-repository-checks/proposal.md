# Proposal: run the repository checks of a caller in k8s-validate.yml

## Why
dan-petty/infra (job `k8s-templates` of `ci.yml`) and a second repository of dan-petty each run checks of their own Kubernetes tree in a job that calls external actions (`actions/checkout`, `jdx/mise-action`, and in the second one `astral-sh/setup-uv`) (#82). The owner rule is that a workflow with an external action lives in this repository as a real reusable workflow. The two jobs share one shape: check out, install the tools that `mise.lock` names, run a list of make targets or scripts one after the other with a time limit each.

## What Changes
- `k8s-validate.yml` gets the job `Repository checks`, which runs only when the caller gives the input `check-targets`.
- The job checks out the caller and the runner script of its own commit, installs the pinned mise program, installs the `tools` of the `mise.toml` and `mise.lock` of the caller with `mise install --locked`, runs the optional `setup-target` one time, and runs each line of `check-targets` in order with `scripts/run-checks.sh`.
- `scripts/run-checks.sh` checks each line before the first runs, runs each line in a log group under `timeout`, and on the first failure writes an error that names the line, adds a row to the step summary and exits 1.
- New inputs: `check-targets`, `setup-target`, `tools`, `working-directory`, `timeout-minutes`. The existing inputs stay.
- The job `Validate` gets a condition: it runs unless the caller gives `check-targets` and none of `kustomize-roots`, `helm-charts` and `promtool-rules`. A caller of today gives no `check-targets`, so it sees no change.
- `ci.yml` calls the job on the fixture `tests/fixtures/repository-checks/`, and the job `K8s script` runs `tests/test-run-checks.sh`.

## Capabilities
- `shared-workflow-k8s-validate` (modified by added requirements): the job `Repository checks`, its runner script and the condition of `Validate`.

## Impact
- No current caller changes behavior, so the change is not breaking, and its type is `feat`.
- After the release, dan-petty/infra replaces `k8s-templates` with one call with `tools` and two lines of `check-targets`, and the second repository replaces its job with one call with `setup-target` and its make targets. Their check names become `<caller job> / Repository checks`, so a ruleset that names the old job names must change at the same time (README.md, "Repository checks").
- The second repository adds `uv` to its `mise.toml` and `mise.lock`, and drops the literal uv version of its workflow.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01.
- The steps of both jobs run through `scripts/run-checks.sh` on a clone of each repository at `main`, all with exit 0: infra with `mise install --locked kustomize yq helm kubeconform` and its two test scripts, and the second repository with its setup target and its nine check targets, with its own cache folders.
- The check script of the second repository declares `requires-python` with a minimum of 3.14 in its PEP 723 header, and `uv run --script` selects a managed CPython for it, so the `python-version` of `setup-uv` is not needed.
- GitHub documents the `timeout-minutes` of a job and the keyword `if` of a job of a called workflow with the `inputs` context ([context availability](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts#context-availability)).
- GNU `timeout` sends its signal to the process group of the command unless `--foreground` is given, so a `make` and its children stop together.
- Not run: the job on a GitHub runner with a caller (CI of this pull request runs it on the fixture), and the second repository with `uv` taken from its own `mise.lock`.

## Existing Tool Considered
[make](https://www.gnu.org/software/make/) and the scripts of the caller do the checks, GNU `timeout` limits them, [mise](https://mise.jdx.dev/) installs the tools at the checksums of `mise.lock`, and [jdx/mise-action](https://github.com/jdx/mise-action) and [actions/checkout](https://github.com/actions/checkout) stay the only external actions. No open tool runs a named list of make targets with a limit and a name on failure: [just](https://github.com/casey/just) and [mise tasks](https://mise.jdx.dev/tasks/) run tasks, but each needs a task file that each caller would then write, and neither names a failed target with a GitHub annotation. The change builds one script of about 100 lines, and its test of about 130 lines. The build costs about 40 000 tokens and one hour; the script has no dependency to keep. The change deletes no code of this repository.
