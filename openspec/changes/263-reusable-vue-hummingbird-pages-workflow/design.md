# Design: Reusable Vue, Hummingbird, and OpenUI GitHub Pages workflow

## Decisions
1. **Single reusable workflow with `deploy` gate**: `.github/workflows/pages.yml` exposes `build` (always runs) and `deploy` (runs only when `inputs.deploy` is `true`). This lets callers validate builds on pull requests (`deploy: false`) and publish on `main` pushes (`deploy: true`) using one pinned workflow reference.
2. **Inputs passed only through `env:`**: Every `workflow_call` input (`strict`, `project-review-url`, `site-title`, `devops-cli-ref`) flows into shell steps via `env:` variables so `run:` scripts hold zero `${{ }}` template expressions (satisfying `zizmor` template-injection checks).
3. **Devtools container opt-out**: The `build` job accepts `container` (`boolean`, default `true`) using the same pinned `ghcr.io/dan-petty/devtools` image expression that Renovate tracks, while the lightweight `deploy` job runs directly on `ubuntu-26.04` to call `actions/deploy-pages`.
4. **Offline structural verification**: `tests/test-pages.sh` validates trigger, permissions, inputs, container image pin, pinned action SHAs, step order, env-only input passing, and `actionlint` exit status offline with no runner or network.

## Rejected Alternatives
- **Per-repository bespoke Pages workflows**: Rejected because updating shared assets, action SHAs, or strict site checks across 8+ repositories would duplicate boilerplate and drift over time.
- **Bundling Node/Vite builds in every repo**: Rejected because `devops docs site build --renderer vue` ships pre-built self-hosted Vue 3, Hummingbird, and OpenUI assets directly, keeping builds under 10 seconds with zero Node dependency in caller repos.
