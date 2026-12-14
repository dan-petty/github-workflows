# Proposal

## Why

Issue #247: the repository template added `.github/workflows/private-data.yml` and `.github/workflows/pre-commit.yml` in v0.18.0 (#237). Consumer repositories fail the template update on v0.18.x for three reasons:

1. The template caller `.github/workflows/private-data.yml` never passes `gitleaks-config`, so a repository with its own `.gitleaks.toml` (infra, devops-cli) runs the shared rules alone and fails on its allowlisted paths and values.
2. The template always renders `.github/workflows/pre-commit.yml`, so a repository whose CI already runs pre-commit in a synced language environment (devops-cli) fails `Pre-commit / Run` in the devtools container on local virtual-environment hooks.
3. The shared `.gitleaks.toml` refuses public values that name no private host or hardware: the cloud metadata address `169.254.169.254` and `169.254.169.254/32` (danielpetty.com), the Podman default bridge subnet `10.88.0.0/16` and the Azure AKS Overlay default pod CIDR `10.244.0.0/16` (devcontainer-features, infra), and the Linux kernel pseudo-device `/dev/fuse` (devcontainer-features).

## What Changes

- `.gitleaks.toml`: allowlist `169.254.169.254` and `169.254.169.254/32` in `link-local-ipv4`, `10.88.0.0/16` and `10.244.0.0/16` in `private-ipv4`, and `/dev/fuse` in `device-path`.
- `copier.yml`: add `gitleaks_config` (`type: str`, default `""`) and `pre_commit_workflow` (`type: bool`, default `true`), and exclude `.github/workflows/pre-commit.yml` when `pre_commit_workflow` is `false`.
- `templates/repository/{{_copier_conf.answers_file}}.jinja`: omit `gitleaks_config` when empty and `pre_commit_workflow` when `true`, so existing renders keep their `.copier-answers.yml` unchanged.
- `templates/repository/.github/workflows/private-data.yml.jinja`: validate `gitleaks_config` as a relative path with no `..` segment or whitespace, and render `gitleaks-config: <path>` under `with:` when set.
- `tests/test-private-data-scan.sh` and `tests/test-repository-template.sh`: add cases for the new allowlists, the two answers, invalid `gitleaks_config` values, and `copier update` preservation.
- `README.md` and `templates/README.md`: document the allowlist entries and the two template answers.
- The change fits one pull request and has spec deltas because consumers observe the new allowlists and template answers.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-private-data`: allowlist the public IMDS address, Podman and AKS Overlay default CIDRs, and `/dev/fuse` in the shared rules, and let the template caller pass `gitleaks-config`.
- `shared-workflow-pre-commit`: let a repository exclude the rendered `.github/workflows/pre-commit.yml` caller with `pre_commit_workflow: false`.

## Impact

- No breaking change. Both answers default to the current behavior (`gitleaks_config: ""` and `pre_commit_workflow: true`) and stay out of `.copier-answers.yml` at their defaults.
- Consumer repositories get the shared allowlists on the next release tag with no answer change, and repositories with custom `.gitleaks.toml` or CI pre-commit jobs can opt in through `copier update --data`.

## Feasibility

Confirmed on 2026-12-14 on `origin/main` (`2aeffdb`):

- `templates/repository/.github/workflows/private-data.yml.jinja` passes only `runs-on` under `with:`, while `.github/workflows/private-data.yml` already declares `inputs.gitleaks-config`.
- `copier.yml` already uses `_exclude` for optional workflows (`.github/workflows/release.yml`) and omits default answers in `templates/repository/{{_copier_conf.answers_file}}.jinja` (`release_publish_permissions`).
- Failed GitHub Actions runs on `dan-petty/infra#538`, `dan-petty/devops-cli#9815`, `dan-petty/danielpetty.com#283`, and `dan-petty/devcontainer-features#119` confirm each finding and exit code.

## Existing Tool Considered

gitleaks (MIT) and Copier (MIT), which this repository already uses. gitleaks rule allowlists (`[[rules.allowlists]]`) and Copier questions (`copier.yml` + `_exclude`) cover the whole need with no new tool and no new code to delete.
