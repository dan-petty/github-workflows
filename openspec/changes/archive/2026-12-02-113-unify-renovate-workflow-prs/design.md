# Design: unify Renovate workflow and template pull requests

## Approach
Assign `commitMessagePrefix: "fix(deps):"` across all of `.github/workflows/**` (for `github-actions`) and across `templates/**` and `.pre-commit-config.yaml`, with no `additionalBranchPrefix`. Because every copy of a shared dependency (`actions/checkout`, `ghcr.io/dan-petty/devtools`, `pre-commit-hooks`) now shares the same branch template (`renovate/*`) and commit prefix (`fix(deps):`), Renovate updates `ci.yml` and the reusable workflows together in a single pull request.

## Rejected Alternatives
- **Keep `chore(deps):` on `ci.yml` and rely on `groupName` alone**: Rejected because Renovate splits branches or produces inconsistent prefixes when updates in one branch specify conflicting `commitMessagePrefix` values. Furthermore, any change shared with reusable workflows still requires a `fix(deps):` patch release anyway.
- **Move shared workflow CI calls out of `ci.yml`**: `ci.yml` already calls local reusable workflows `./.github/workflows/<name>.yml`, while running its setup and `container: image:` directly; aligning Renovate's prefix avoids unnecessary churn in `ci.yml`.
