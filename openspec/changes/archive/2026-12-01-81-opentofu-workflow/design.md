# Design

## Decisions
- **The tools come from the `mise.toml` and `mise.lock` of the caller.** The OpenTofu version of a repository follows its providers and modules, and Renovate updates it in the repository that holds the code, where its own checks run. The library pins the actions and the mise program. The job reads the mise config of the caller, which `lint.yml` and `k8s-validate.yml` do not, because those tools are the library's.
- **The job puts the folders of the tools on `PATH` and runs no `mise exec`.** `mise bin-paths opentofu tflint trivy` gives the folders, so a `[env]` table or a task of the mise config of the caller sets no variable of a step.
- **The steps are a script of this repository,** `scripts/opentofu-check.sh`, as `k8s-validate.sh` is. The workflow checks out the commit of the workflow into `.workflow-source` with a sparse checkout of the one file, and checks that the commit is `job.workflow_sha`. A local run and the test run the same steps.
- **The caller gives each path as an input, relative to the repository root.** The folder, the example patterns, the tflint config, the trivy ignore file and the test script are the only facts of one caller that the job needs. An empty `examples` selects `<directory>/examples/*`, the layout of the README of the examples of infra.
- **The values of an example come from `<example>/<name>.tfvars.example`.** trivy evaluates the expressions that use a variable only with a value, and an example of infra gives the values in this file. A folder with no such file gets none.
- **Each step is its own step of the job,** as the job of infra has it, so a failed run names the failed check. The job has no matrix: the four examples of infra run in about one minute in all.
- **The job gives `github.token` to the step tflint only,** as the job of infra does, for the plugin releases that tflint reads from GitHub. The permission is `contents: read`.
- **No ignore file selects no `--ignorefile`.** trivy then reads its default file `.trivyignore` of the repository root. The behavior is the one of `k8s-validate.yml`, and #46 decides it for both.

## Rejected alternatives
- **The versions as inputs of the workflow.** A caller would then repeat the version of its `mise.toml`, and Renovate would update two places.
- **The tools from the `mise.lock` of this repository,** as `k8s-validate.yml` does. The checks of infra then run OpenTofu at a version that its providers do not name, and an update of the library would change the validation of the code of each caller.
- **A step of the setup actions of OpenTofu and tflint.** They add two external actions with no checksum of the binary, and the job already installs trivy with mise.
- **The test `tests/test-trivyignore.sh` in the library.** It tests the expiry feature of trivy, which trivy tests. dan-petty/infra#289 deletes it from infra, and the input `test-script` stays for a caller test that tests the code of the caller.
- **A matrix of the examples.** Each job repeats the install of the three tools, which costs more than the checks do.
