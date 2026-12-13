# Design

## Decisions

- **No checkout step.** The action reads the label file through the GitHub API at the workflow SHA. A checkout would grant no more and would add an action to pin.
- **Permissions.** The workflow sets `permissions: {}`. The job gets `contents: read` (the Contents API read) and `issues: write` (the label write). Each caller sets `permissions: {}` at the top level and grants the same two permissions on the calling job, because a called workflow can only reduce the permissions of its caller.
- **Triggers.** A push to `main` with a path filter, and `workflow_dispatch`. No schedule, because a declared label changes only with a change of the file.
- **`skip-delete: true`.** The workflow labels `type/*` and `status/*` are not in the file. They come from devops-cli.
- **The pin of the rendered caller.** The copier update moves it, as for `pr-title.yml` and `release.yml`.
- **The `self-repository` ignore.** `labels-caller.yml` joins `ci.yml`, `pr-title-caller.yml` and `release-caller.yml` in `.github/zizmor.yml`, because actionlint refuses the form `$/...`.
- **The input `runs-on`.** As in the other workflows: empty selects `ubuntu-26.04`.

## Rejected alternatives

- **`issues: write` at the top level.** Each job would get a write permission that it does not use.
- **A pull request run with `dry-run`.** It would grant `issues: write` before the merge.
- **A schedule.** It adds runs and no change.
- **Each push to each branch.** A branch can hold a label file that is not on `main`.
- **The Renovate github-actions manager for the pin of the rendered caller.** Renovate and the copier update would change the same pin and conflict.
