# Proposal: share the OpenTofu checks as a reusable workflow

## Why
The job `tofu` of `ci.yml` in dan-petty/infra runs `tofu fmt`, tflint, `trivy config` and `tofu validate` with two external actions (`actions/checkout`, `jdx/mise-action`) in a file of the caller (#81). Each workflow that runs an external action belongs in this repository, as a reusable workflow with inputs, so a caller holds only its triggers, its permissions and the call.

## What Changes
- The new reusable workflow `opentofu.yml` runs the job `OpenTofu` on the checkout of a caller. Its steps are `tofu fmt -check -recursive`, `tflint --init` and `tflint --recursive`, `trivy config` of each example, `tofu init -backend=false` and `tofu validate` of each example, and an optional script of the caller.
- The inputs are `directory`, `examples`, `tflint-config`, `trivy-ignorefile`, `test-script` and `runs-on`. The caller passes each path of its own files, so the library holds no logic of one caller.
- `scripts/opentofu-check.sh` holds the steps, so a local run gives the result of the job. `tests/test-opentofu-check.sh` tests it on the fixture `tests/fixtures/opentofu/` and on copies with one defect each.
- The job installs OpenTofu, tflint and trivy from the `mise.toml` and `mise.lock` of the caller. This repository pins only the actions and the mise program.
- `ci.yml` calls the workflow for the fixture in the job `opentofu` (check `OpenTofu run / OpenTofu`), runs the test of the script in the job `opentofu-script`, and adds both to the gate.
- `mise.toml` and `mise.lock` pin OpenTofu and tflint for the checks of this repository. Renovate keeps them as `chore(deps)`: no caller reads them.

## Capabilities
- `shared-workflow-opentofu` (new): the reusable workflow, its inputs and the source of its tools.

## Impact
- No current caller changes behavior, so the change is not breaking, and its type is `feat`.
- dan-petty/infra then deletes its job `tofu` steps, and calls the workflow after the release. The check `OpenTofu` of its job becomes `<caller job> / OpenTofu`. That change is one of dan-petty/infra.
- The test `tests/test-trivyignore.sh` of infra tests trivy itself, and dan-petty/infra#289 deletes it. The workflow keeps no copy of it.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01.
- OpenTofu 1.13.11, tflint 0.66.0 and trivy 0.76.2 are the versions of `mise.toml` of dan-petty/infra at `64c3e0f` and of this change.
- The five steps of the job, run with `scripts/opentofu-check.sh` in a checkout of dan-petty/infra, exit 0 on the four examples `aws`, `azure`, `example` and `gcp`. The commands of the job `tofu` of `ci.yml` of infra, run in the same checkout, also exit 0. Without `--ignorefile`, the step trivy fails on the finding AWS-0104 of the example `aws`.
- `terraform_data` is a resource of the OpenTofu core, so the fixture needs no provider, no registry and no credential, and `tofu init` and `tofu validate` run offline.
- `tflint --init` downloads no plugin when the config enables the `terraform` ruleset, which tflint bundles.
- A called workflow reaches the `mise.toml` of the caller in the checkout of the caller. `mise bin-paths opentofu tflint trivy` prints the folders of the three tools, so the job runs them from `PATH` and exports no variable of the mise config.

## Existing Tool Considered
OpenTofu, tflint and trivy do each check, and [mise](https://mise.jdx.dev/) installs them from the lock file of the caller. [opentofu/setup-opentofu](https://github.com/opentofu/setup-opentofu) and [terraform-linters/setup-tflint](https://github.com/terraform-linters/setup-tflint) install one tool each and read no lock file, so a third tool and its checksum would need another action. The change builds no checker: the script of about 150 lines loops over the example folders and calls the three tools. The change deletes the job `tofu` of `ci.yml` of infra after the release, and nothing of this repository.
