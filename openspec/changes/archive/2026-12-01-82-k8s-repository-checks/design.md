# Design

## Decisions
- **One job in `k8s-validate.yml`, not a new file.** The checks that the job runs are checks of Kubernetes trees, and the caller of both jobs is often one repository. A new file would repeat the input `runs-on` and the pins.
- **The job needs no `setup-uv`.** A caller that needs `uv` names it in `tools`, and mise installs it at the checksum of the `mise.lock` of the caller. `uv` then reads the `uv.lock` and the `requires-python` of the caller. So the version of uv lives in one file that Renovate updates, and the job has two external actions, `actions/checkout` and `jdx/mise-action`.
- **A line is a make target, or a path with a `/`.** The form needs no syntax of a shell, so an input cannot carry a command. The runner script takes the lines as text, checks each one before the first runs, and passes each as separate words to `make` or to the file.
- **The minutes follow the name on the same line.** A step of the caller had its own `timeout-minutes`, and a list of lines cannot hold steps. Five minutes is the default, and the job `timeout-minutes` (30 by default) is the outer limit, so the inner limit fires first.
- **A decimal number of minutes is valid.** `timeout` accepts `0.02m`, so the test can stop a target after about a second with no switch in the script that only a test uses.
- **The first failure stops the job.** Each step of the replaced jobs stopped the later steps. The error names the line, so the failed target is visible in the annotations of the run.
- **The runner script leaves the workspace.** The checkout of this workflow goes to `.workflow-source` and the job moves the script to `$RUNNER_TEMP`. A check can compare `git status` before and after a run, and the folder of a second checkout would show there.
- **The job reads the mise config of the caller; `Validate` does not.** The caller runs its own code here, so the config of the caller is not a risk that the job removes. The job keeps `env: false` on the mise action, so the config exports no variable to later steps.
- **`UV_MANAGED_PYTHON=1` is set on the job.** A caller env does not pass to a called workflow. A caller sets the same value in its own workflow.
- **The condition of `Validate` is a negation.** It runs when `check-targets` is empty, so each call of today runs it. It also runs when the call gives an input of its checks.

## Rejected alternatives
- **A separate input `setup-target`.** A line of `check-targets` that comes first does the same work, so the input only adds a step, a row of the README and a second path in the spec.
- **A step for each line.** A called workflow cannot build steps from an input. A matrix of jobs would install the tools again for each line.
- **`just` or mise tasks.** Each caller would need a task file, and the job would still need the same time limit and the same failure message.
- **A composite action of the checks.** The caller would then choose the runner, the permissions and the steps again, and the check would have no stable name.
- **`astral-sh/setup-uv`.** It adds an external action and a version literal in the caller. mise and `mise.lock` give the same binary at a checksum, as `ci.yml` of this repository does.
- **Tools installed with `mise install --locked` and no names.** infra would install each tool of its `mise.toml`, such as OpenTofu and the Ansible tools, for a job that needs four.
