# Design: Template pages_workflow and self-caller

## Decisions
1. **Opt-in `pages_workflow` (default `false`)**: Keeps existing default repository renders byte-identical while letting any repository enable `.github/workflows/pages.yml` via `copier update --data pages_workflow=true`.
2. **Self-caller `.github/workflows/pages-caller.yml`**: Follows the exact pattern of `labels-caller.yml` and `release-caller.yml` (`uses: $/.github/workflows/pages.yml` on `push` to `main` and `workflow_dispatch`).
3. **Zero lint or zizmor issues**: Both the self-caller and rendered template file use `permissions: {}` at top level, least-privilege job permissions (`contents: read`, `pages: write`, `id-token: write`), and `concurrency` with `cancel-in-progress: false`.
