# Design

## Decisions

- **Put the text in "Call the reusable workflows", after the `pr-title.yml` paragraph.** That section holds the concurrency rules of the caller workflows, and `ci.yml` calls the reusable workflows.
- **State the form of `.github/workflows/ci.yml`.** Group `${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}` and `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`. A pull request run shares the group of its number and cancels an older run. A push run and a manual run get `github.run_id`, so no other run cancels them.
- **State the case that needs another group.** A workflow whose tag, scheduled or manual runs change one resource of a ref sets `group: ${{ github.workflow }}-${{ github.ref }}` with `cancel-in-progress: false`, so a running publish is not cancelled.
- **Prove the text with `grep -F -q` commands, not a new test script.** The change is documentation. A new script would need a new job in `ci.yml`, a file that other pull requests also edit.

## Rejected alternatives

- **One group per ref with `cancel-in-progress: true`.** It cancels the push run of `main` when a newer push starts, the defect of #52 and dan-petty/infra#296.
- **No `concurrency` block.** A superseded pull request run keeps running and uses runners for a commit that is no longer the head.
- **A group with `github.sha` for each push.** A push run and a manual run of one commit share a group.
- **A new top-level section or a place in "Checks".** The first splits the concurrency rules into two places. "Checks" describes the jobs of `ci.yml`, not the concurrency of a run.
- **`queue: max` with one group per ref.** actionlint 1.7.12 refuses the `queue` key, so the lint of the workflows would fail.
