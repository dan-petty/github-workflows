# Proposal: #349

## Why

The step `Install the collections` of `ansible.yml` downloads each collection from Ansible Galaxy in each run. When Galaxy does not answer, the job fails, also for a change that touches no pin. Galaxy has answered HTTP 503 since 2026-12-26 at about 16:25 UTC, and the required check of dan-petty/homelab failed for this reason (dan-petty/homelab#2431).

## What Changes

- `ansible.yml` restores the installed collections from a cache under the digest of the requirements file. It installs them, and saves the cache, only when no cache has this digest.
- The header, the input text and the README say that the file must name exact versions.
- The fixture takes its collection from the git repository of the collection, so the CI of this repository needs no answer of Galaxy.
- No input, permission or check name changes.

## Capabilities

- Modified: `shared-workflow-ansible`

## Impact

- One workflow, one fixture and the README. The change fits one pull request.

## Feasibility

- `k8s-validate.yml` uses `actions/cache/restore` and `actions/cache/save` in the same image, at the pinned commit that this change takes.
- With Galaxy down, `ansible-galaxy collection install -r requirements.yml` in `tests/fixtures/ansible` ends in 2 s, and `make syntax lint` passes.

## Existing Tool Considered

`actions/cache` covers the need. `nick-fields/retry` covers a failure of some seconds, and this outage lasts for hours. A mirror of Galaxy, such as Pulp, is a service to run for nine collections.
