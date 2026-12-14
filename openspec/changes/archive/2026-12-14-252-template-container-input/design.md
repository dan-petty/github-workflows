# Design

## Decisions

1. **Pass `container: ${{ vars.RUNNER == '' }}` directly in the three template callers.**
   - Mirrors the existing convention in `dan-petty/homelab/.github/workflows/k8s.yml`.
   - When `vars.RUNNER` is unset or empty, the job runs on `ubuntu-26.04` inside the pinned `devtools` container (`container: true`).
   - When `vars.RUNNER` is set to a self-hosted devtools runner scale set, `container: false` runs the job directly on the runner pod with no Docker daemon required.

2. **Add `private_data_workflow` (`type: bool`, default `true`) mirroring `pre_commit_workflow`.**
   - Public repositories keep the default (`true`, omitted from `.copier-answers.yml`) and get `.github/workflows/private-data.yml`.
   - Private infrastructure repositories (such as `homelab`) that intentionally store private addresses, local hostnames and hardware device paths set `private_data_workflow: false` and rely on their secret-only gitleaks pre-commit hook instead of fighting the public-repo guard.
