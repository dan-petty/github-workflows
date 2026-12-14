# Proposal

## Why

Issue #252: `pr-title.yml`, `pre-commit.yml` and `private-data.yml` always start a job container with `ghcr.io/dan-petty/devtools`, unlike `ansible.yml` and `k8s-validate.yml` which accept `inputs.container` (default `true`, #206). A repository whose `vars.RUNNER` names a self-hosted runner scale set that is already the devtools image (and has no Docker binary, such as `homelab`) fails all three checks with `docker: command not found`. In addition, a private infrastructure repository intentionally holds private addresses, local hostnames and device paths and needs to omit the public-repository private-data guard workflow while keeping its own secret-scanning pre-commit hook.

## What Changes

- `.github/workflows/pr-title.yml`, `.github/workflows/pre-commit.yml`, `.github/workflows/private-data.yml`: add the `boolean` input `container` (default `true`) and use the conditional `container:` image expression already parsed by `.github/renovate.json`.
- `templates/repository/.github/workflows/pr-title.yml.jinja`, `pre-commit.yml.jinja`, `private-data.yml.jinja`: pass `container: ${{ vars.RUNNER == '' }}` under `with:`.
- `copier.yml` and `templates/repository/{{_copier_conf.answers_file}}.jinja`: add `private_data_workflow` (`type: bool`, default `true`, omitted at default) and exclude `.github/workflows/private-data.yml` when `false`.
- `tests/test-container-input.sh` and `tests/test-repository-template.sh`: cover `container` on all five devtools reusable workflows and `private_data_workflow=false` on the template.
- `README.md` and `templates/README.md`: document `container` on the three workflows and `private_data_workflow`.
- Fits one pull request and modifies `reusable-workflow-runner` and `shared-workflow-private-data`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `reusable-workflow-runner`: extend the `container` input requirement to `pr-title.yml`, `pre-commit.yml` and `private-data.yml`, and pass `container: ${{ vars.RUNNER == '' }}` from their template callers.
- `shared-workflow-private-data`: allow a repository to exclude `.github/workflows/private-data.yml` with `private_data_workflow: false`.

## Impact

- No breaking change. `inputs.container` defaults to `true`, `vars.RUNNER == ''` evaluates to `true` when `RUNNER` is unset (GitHub-hosted runners) and `false` on self-hosted devtools runners, and `private_data_workflow` defaults to `true` (omitted from `.copier-answers.yml`).

## Feasibility

Confirmed on 2026-12-14 on `origin/main` (`c9a3aa5`):

- `ansible.yml` and `k8s-validate.yml` already implement `inputs.container` (#206) and `.github/renovate.json` already matches `/^\.github/workflows/[^/]+\.ya?ml$/`.
- `dan-petty/homelab#1454` failed `PR Title`, `Pre-commit` and `Private-data guard` with `##[error]docker: command not found` on `runner-homelab-runner-*`, while `homelab`'s `k8s.yml` passes `container: ${{ vars.RUNNER == '' }}` and succeeds.

## Existing Tool Considered

GitHub Actions reusable workflow inputs, Copier `_exclude` (MIT), and Renovate's existing `custom.regex` manager in `.github/renovate.json`. No new tool is added and no internal code is deleted.
