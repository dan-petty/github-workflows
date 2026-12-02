# Proposal: inputs for collection requirements and extra Renovate configs

## Why
Two callers cannot use the shared jobs for what they check today (#104, which replaces #100). The playbooks of dan-petty/homelab use collections, and the devtools image holds none, so the module of a collection does not resolve in ansible-lint or in a syntax check. dan-petty/infra keeps the presets `renovate/base.json` and `renovate/k8s.json`, and `lint.yml` validates only the default locations.

## What Changes
- `ansible.yml` gets the input `requirements-file`. When it is set, the step `Install the collections` runs `ansible-galaxy collection install -r "$REQUIREMENTS_FILE"` before ansible-lint and the check targets. Empty changes nothing. This is the one package install of the job, which the owner chose on 2026-12-02.
- `lint.yml` gets the input `renovate-config-files`, one path on each line. When it is set, a second step runs the validator action with `config_file_path`. The existing step keeps the default locations and its `hashFiles` condition.
- The fixture `tests/fixtures/ansible` gets `requirements.yml` (`ansible.posix`) and the playbook `needs-collection.yml`, which the make target `syntax` checks. The fixture `tests/fixtures/renovate/extra.json` is a valid config. `ci.yml` passes both to its calls.
- README.md and the header comments describe the inputs. README.md no longer says that a caller gate job uses `re-actors/alls-green`.

## Capabilities
- `shared-workflow-ansible` (modified): a new requirement for the input, and the requirement of the image.
- `shared-workflow-lint` (modified): a new requirement for the extra files.

## Impact
- A caller that sets no input behaves as with v0.6.1, so the change is not breaking, and its type is `feat`.
- The install step downloads the collections of the file from Galaxy or a git source. Its time depends on the file. The step has a timeout of 5 minutes.
- The second validator run adds one npx call, only for a caller that sets the input.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-02.
- The image `ghcr.io/dan-petty/devtools:1.7.0`: `ansible-galaxy collection install -r requirements.yml` of the fixture installs `ansible.posix` 2.2.2 into `~/.ansible/collections`. Then `ansible-playbook --syntax-check needs-collection.yml` passes, and it exits 4 without the install. `ansible-galaxy collection install -r collections/requirements.yml` of dan-petty/homelab installs its five collections, and `ansible-playbook --syntax-check` of its playbook `02_nvidia.yaml` passes.
- `suzuki-shunsuke/github-action-renovate-config-validator` v2.4.1, `action.yaml`: `config_file_path` takes one file on each line. With it set, the action validates only those files, so the default locations need the existing step.
- ansible-lint action: it needs `wget` and installs its own ansible-lint, so it cannot run in the container of the job.

## Existing Tool Considered
`ansible-galaxy collection install -r` and the validator action that `lint.yml` already uses. The change builds no code: two inputs, two steps and two small fixtures. It deletes no internal code.
