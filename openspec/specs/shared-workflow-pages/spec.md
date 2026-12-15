# shared-workflow-pages Specification

## Purpose

Provide a reusable GitHub Actions workflow (`pages.yml`) that builds, verifies, and optionally deploys a self-hosted Vue 3, Hummingbird, and OpenUI static GitHub Pages site for any repository.

## Requirements

### Requirement: Reusable Vue, Hummingbird, and OpenUI GitHub Pages workflow
`.github/workflows/pages.yml` SHALL be a `workflow_call` workflow with top-level `permissions: {}` that runs `devops docs site build --renderer vue` inside the pinned `ghcr.io/dan-petty/devtools` image, verifies the static output contains `index.html`, `.nojekyll`, `search-index.json`, and `assets/ui/devops-ui.{css,iife.js}` with zero `.md` files, and uploads and deploys the Pages artifact only when `inputs.deploy` is `true`.

#### Scenario: Workflow passes structural, security, and lint validation offline
- **WHEN** `tests/test-pages.sh`, `actionlint`, `zizmor --offline .github/`, and `yamllint --strict` run against `.github/workflows/pages.yml`.
- **THEN** Every validator exits 0 with all actions pinned to 40-character commit SHAs, all inputs passed via `env:`, and `deploy` gated on `inputs.deploy`.

### Requirement: Optional Pages workflow in repository template and self-caller
`copier.yml` SHALL provide `pages_workflow` (`bool`, default `false`) that renders `.github/workflows/pages.yml` pinned to the template commit when `true` and omits it when `false`, and `.github/workflows/pages-caller.yml` SHALL call `$/ .github/workflows/pages.yml` to publish this repository's documentation.

#### Scenario: Rendering with pages_workflow=true produces a valid Pages caller
- **WHEN** `tests/test-repository-template.sh`, `actionlint`, `zizmor --offline .github/`, and `yamllint --strict` run.
- **THEN** The default render omits `.github/workflows/pages.yml`, the `pages_workflow=true` render emits a valid `.github/workflows/pages.yml` pinned to the template commit, and all validators exit 0.
