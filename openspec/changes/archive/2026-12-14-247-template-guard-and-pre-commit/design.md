# Design

## Decisions

1. **Explicit `gitleaks_config` template answer instead of auto-detecting `.gitleaks.toml`.**
   - `openspec/specs/shared-workflow-private-data/spec.md` specifies that with no `gitleaks-config` input, `private-data.yml` reads no gitleaks config file of the caller. Auto-detecting `.gitleaks.toml` would break that contract and would fail with exit 2 on repositories whose `.gitleaks.toml` does not yet extend `.workflow-source/.gitleaks.toml`.
   - Adding an explicit Copier answer `gitleaks_config` preserves the contract and matches the existing pattern of `release_publish_permissions` (validated in the `.jinja` file with `mandatory`, omitted from `.copier-answers.yml` when empty).

2. **Boolean `pre_commit_workflow` exclusion instead of a `skip` input on `pre-commit.yml`.**
   - Repositories like `devops-cli` already run every hook of `.pre-commit-config.yaml` inside their own CI job after syncing the project virtual environment. A `skip` list would duplicate a second workflow on every pull request and drift whenever a new local hook is added.
   - Adding `pre_commit_workflow` (default `true`, excluded via `_exclude` when `false`, omitted from `.copier-answers.yml` when `true`) matches `release_flow` and keeps zero drift for default repositories.

3. **Shared allowlists only for public vendor/kernel constants.**
   - `169.254.169.254` and `169.254.169.254/32` are the standard cloud Instance Metadata Service address.
   - `10.88.0.0/16` (Podman default bridge subnet) and `10.244.0.0/16` (AKS Overlay and Flannel default pod CIDR) match the same criterion as the existing k3s defaults `10.42.0.0/16` and `10.43.0.0/16`: public default CIDRs that name no host.
   - `/dev/fuse` is a standard Linux kernel virtual filesystem pseudo-device that names no host hardware.
   - Host addresses inside those subnets, other link-local addresses, and device names that only start with the pseudo-device prefix remain refused.
