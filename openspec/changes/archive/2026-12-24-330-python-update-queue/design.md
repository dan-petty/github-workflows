# Design

## Decisions

- The setting stands in the rule that holds the pull request, because only this rule needs it. The other updates open in the run that pushes them.
- `keepUpdatedLabel` and not `conflicted` alone: a red pull request would stay red after its cause ends, which dan-petty/infra#306 repaired. A held branch has no pull request and thus no label, so the label does not bring the wait back.
- `conflicted` and not `never`: Python updates share one lock file, so a merge can put another branch in conflict, and Renovate must write that branch again.

## Rejected alternatives

- `prPriority` for the devtools image in dan-petty/devops-cli: Renovate sorts the waiting updates with it, but a full limit still lets none of them start.
- A higher `prConcurrentLimit`: the held branches would fill it again.
- `prCreation: immediate` for Python updates: an update that uv cannot lock would then open a red pull request, which #215 removed.
- A setting that pushes only the red branches again after a commit on `main`: Renovate 45.51.0 has none. `rebaseWhen` does not read the status of the branch.
