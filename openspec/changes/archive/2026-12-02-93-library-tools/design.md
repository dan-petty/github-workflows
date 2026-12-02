# Design

## Decisions
- **The install steps copy `lint.yml`.** Same sparse checkout, `MISE_CEILING_PATHS`, commit check and `mise install --locked` in `.workflow-source`, so one pattern serves each job.
- **`mise bin-paths` names the tools.** The folder `.workflow-source` then holds the only config, and the PATH gets only the tools that the job installed.
- **`Repository checks` installs before it removes `.workflow-source`.** The folder still leaves the workspace before the first line runs.

## Rejected alternatives
- **A composite action of the install.** It adds a mechanism for three copies of five lines, and the owner rule keeps each external action in a workflow.
- **The caller keeps its files and Renovate ignores them.** The files stay unused text in each caller, and a version in two places can differ.
