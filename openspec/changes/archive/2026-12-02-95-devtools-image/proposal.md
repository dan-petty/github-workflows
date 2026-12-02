# Proposal: run the reusable workflows in the devtools image

## Why
The reusable workflows install their tools at run time (#95): `jdx/mise-action` and `mise install --locked` in six workflows, `uv sync` and `npm ci` in `lint.yml` and `ci.yml`. This needs `mise.toml`, `mise.lock`, `pyproject.toml`, `uv.lock`, `package.json` and `package-lock.json`, the `.workflow-source` checkout that feeds them, and a Renovate rule for each pin. `opentofu.yml`, `ansible.yml` and the job `Repository checks` also read the `mise.toml` or `uv.lock` of the caller, so each caller keeps tool pins. The owner direction of 2026-12-02 is: no package install in a GitHub workflow unless it publishes a container image, and no `mise.toml` or `mise.lock` outside devtools.

## What Changes
- Each job of `lint.yml`, `private-data.yml`, `k8s-validate.yml` (both jobs), `opentofu.yml` and `ansible.yml`, and each tool job of `ci.yml`, runs in `container: image:` with the devtools image as a tag with its digest, and calls the tools from `PATH`.
- Delete each mise step, `uv sync` and `npm ci`, the `MISE_*` and `UV_*` variables, and the sparse checkout of the mise and lock files. The jobs that need a script of this repository keep the checkout `.workflow-source` of that script only.
- **BREAKING**: delete the input `setup-target` of `ansible.yml` and the input `tools` of `k8s-validate.yml`. A caller needs no `mise.toml`, `mise.lock` or tool pin for these workflows. The check names stay the same.
- `lint.yml` runs the Renovate check with the action suzuki-shunsuke/github-action-renovate-config-validator, pinned to a commit. The step needs the Node of the image.
- Delete `mise.toml`, `mise.lock`, `pyproject.toml`, `uv.lock`, `package.json`, `package-lock.json`, the fixture files `tests/fixtures/repository-checks/mise.*` and `tests/fixtures/ansible/pyproject.toml` and `uv.lock`, the Renovate rules of mise, npm and pep621, and the actionlint option for the label `ubuntu-26.04`, which the actionlint of the image knows.
- Delete from `tests/test-repository-template.sh` the checks that need check-jsonschema and the Renovate validator, which the image does not hold.
- The Renovate rule for `.github/workflows/` other than `ci.yml` already covers the image: the github-actions manager reads each `container:` image, so a bump of the image is a `fix(deps)` update and releases this repository.
- README.md, AGENTS.md, the header of each workflow and templates/README.md describe the image.

## Capabilities
- `shared-workflow-lint`, `shared-workflow-private-data`, `shared-workflow-k8s-validate`, `shared-workflow-opentofu`, `shared-workflow-ansible` (modified): the tools come from the image, not from mise, uv or npm.
- `template-source`, `ci-check-names`, `template-file-owners` (modified): the Renovate rule names the image, and the checks of schemas leave the template test.

## Impact
- A caller of `ansible.yml` that passes `setup-target`, or of `k8s-validate.yml` that passes `tools`, fails at startup: remove the input. A caller of `ansible.yml` gets ansible-core and ansible-lint of the image, so its `uv.lock` pins of them end. A caller of `opentofu.yml` gets OpenTofu, tflint and trivy of the image, so its `mise.toml` and `mise.lock` end. The change is a breaking change, so its type is `feat!`.
- A self-hosted runner needs Docker, or the container hooks of its runner scale set, and a pull from `ghcr.io`. The job `Lint` no longer works without Docker.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-02.
- Image `ghcr.io/dan-petty/devtools:1.7.0` at its digest, run with podman: `actionlint` 1.17.1 (it knows `ubuntu-26.04` and the form `$/`), `gitleaks` 8.30.1, `helm` v4.3.2, `untt` (helm-unittest), `kube-linter` 0.8.3, `kubeconform` v0.8.0, `kustomize` v5.8.3, `tofu` 1.13.11, `promtool` 3.16.0, `tflint` 0.66.0, `trivy` 0.76.2, `yq` v4.54.3, `zizmor` 1.33.1, `jq` 1.8.2, `shellcheck` 0.11.0, `yamllint` 1.38.0, `uv` 0.13.10, Node v24.22.3, `ansible-core` 2.22.0 and `ansible-lint` 26.11.1, `pre-commit` 4.7.0, `copier` 9.19.1, git 2.55.0, make 4.4.1. The image has no `check-jsonschema`, no `renovate-config-validator` and no `release-please`.
- The image user is root and HOME is `/root`, so `actions/checkout` and the writes of the jobs need no `sudo`.
- In the image, with the repository mounted: `actionlint`, `shellcheck`, `zizmor --offline .github/`, `yamllint --strict`, `pre-commit validate-config`, `tests/test-changes-steps.sh`, `tests/test-kube-linter-config.sh`, `tests/test-run-checks.sh`, `tests/test-private-data-scan.sh`, `tests/test-k8s-validate.sh`, `tests/test-opentofu-check.sh`, `tests/test-repository-template.sh`, `scripts/k8s-validate.sh all`, `scripts/opentofu-check.sh all`, `scripts/run-checks.sh` on the fixture, and `ansible-lint`, `make syntax lint` and `test.sh` of the fixture exit 0.
- Renovate `lib/modules/manager/github-actions/extract.ts` reads `job.container` as a Docker dependency (`depType: container`), and the manager page of its documentation lists the `container:` field. The existing rule for `.github/workflows/` therefore updates the line `image: <name>:<tag>@<digest>`.
- The action v2.4.1 of suzuki-shunsuke is MIT licensed, not archived, and has a release of 2026-10-05. It runs `npx @suzuki-shunsuke/renovate-config-validator@latest`, or the version of its input `validator_version`, and skips the install of Node with `node-version: none`.
- Not run here: the container jobs on GitHub, the pull time of the image against the limit of 5 minutes, and the Renovate action.

## Existing Tool Considered
The devtools image carries the tools, and the action suzuki-shunsuke/github-action-renovate-config-validator covers the Renovate check, which the image lacks. Building an install step for each tool, or adding the validator to the image, was rejected by the owner rule. The change builds nothing: it deletes the six lock and manifest files (about 10,400 lines), the mise and install steps of the workflows, and the Renovate rules of mise, npm and pep621.
