# Proposal: unify Renovate workflow and template pull requests

## Why
`.github/renovate.json` previously excluded `.github/workflows/ci.yml` from `fix(deps):` and added `additionalBranchPrefix: "released-"` to reusable workflows and `templates/` (#113). Every release update of a shared action or `ghcr.io/dan-petty/devtools` container image therefore opened two pull requests: one `chore(deps):` pull request for `ci.yml` on `renovate/*` and one `fix(deps):` pull request for the reusable workflows on `renovate/released-*` (for example #109/#110, #107/#108, #101/#102, #92/#97, #71/#72).

## What Changes
- Update `.github/renovate.json` to remove `!.github/workflows/ci.yml` and `additionalBranchPrefix: "released-"`, and apply `commitMessagePrefix: "fix(deps):"` consistently to `.github/workflows/**` (`github-actions`) as well as `templates/**` and `.pre-commit-config.yaml`.
- Update `README.md` ("Releases") and `openspec/specs/template-source/spec.md` to document the unified branch naming and commit prefix.

## Capabilities
- `template-source` (modified): updates of shared actions, container images, and template hooks stay on one standard `renovate/*` branch with `fix(deps):`.

## Impact
- Reduces two pull requests per shared workflow/image/hook update to one `fix(deps):` pull request that still triggers a patch release when reusable workflows or templates change.
- Fits one pull request.

## Feasibility
Confirmed against `.github/renovate.json` and historical PRs (#109/#110, #107/#108, #101/#102, #92/#97, #71/#72) on 2026-12-02. Validated with `renovate-config-validator --strict --no-global .github/renovate.json`.

## Existing Tool Considered
Renovate's built-in `packageRules` matching (`matchManagers`, `matchFileNames`, `commitMessagePrefix`) handles this configuration directly with zero custom code. No internal code is deleted.
