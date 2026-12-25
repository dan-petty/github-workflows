# Proposal

## Why

Green Python updates of dan-petty/devops-cli open no pull request for days (#330). On 2026-12-24 its Dependency Dashboard (dan-petty/devops-cli#6030) lists 10 updates that wait for a status and more than 20 that wait for a free slot, and no open pull request. Eight of the 10 branches are green, and the releases of five of them are five to nine days old, such as `prometheus-client` 0.27.0 of 2026-12-15. The 10 branches fill the limit `prConcurrentLimit`, so the updates of the template, of the devtools image and of uv wait too.

The rule for the manager `pep621` sets `prCreation` to `status-success` (#215). Renovate then opens a pull request only in a run that does not push the branch. With automerge, `rebaseWhen` becomes `behind-base-branch`, so each run after a commit on `main` pushes the branch again. In the week to 2026-12-23, `main` of devops-cli got between 40 and 98 commits a day.

## What Changes

- The rule for `pep621` sets `rebaseWhen` to `conflicted`. A green branch stays as it is, and the next run opens its pull request.
- The rule also sets `keepUpdatedLabel` to `scope/deps`, a label that the preset gives each pull request. So an open pull request follows `main` as today, and a red one gets new checks after a fault of `main` ends. dan-petty/infra#306 asked for that on 2026-12-01, when it removed `conflicted` from the preset.
- One case of `tests/test-renovate-presets.sh` checks that each rule that holds a pull request leaves its branch alone when `main` moves. A second case checks that an open pull request still follows `main`.

The setting needs no change in another repository, because each one reads the preset from the branch `main` of this repository. Three texts of dan-petty/devops-cli and one of dan-petty/infra describe the old behavior and need a correction after the merge. The change fits one pull request.

## Impact

- `renovate/base.json`, `renovate/README.md`, `tests/test-renovate-presets.sh`
- It concerns the repositories with a `pyproject.toml`: dan-petty/devops-cli and dan-petty/danielpetty.com.
- The limits stay: `prHourlyLimit` 2 and `prConcurrentLimit` 10. So a run opens at most two of the waiting pull requests.
- A branch that uv could not lock has no pull request, so it stands still. It gets its next try with a new version, with a conflict, or when a person deletes the branch. A tick of a dashboard box for a whole list also gives it one, but a tick of its own box does not. Today each commit on `main` gives it one, so an update can come later than its cap ends. `fastmcp`, the usual case (dan-petty/devops-cli#9587), had six stable releases of its version 4 from 2026-11-25 to 2026-12-22.
- dan-petty/devops-cli says in `docs/ROUTINE_TASKS.md`, in `.github/renovate.json` and in its spec `renovate-service` that such an update opens when the cap lifts. dan-petty/infra says in its spec `renovate-rebase` that the preset leaves `rebaseWhen` at the default. Each repository corrects its own text.

## Feasibility

- Renovate 45.51.0, `dist/workers/repository/update/branch/index.js:373`: a run with a new commit and `prCreation` other than `immediate` returns `pending`. `reuse.js:153-170`: `automerge=true` turns `auto` into `behind-base-branch`.
- The real Renovate 45.51.0 ran eight times against a local git repository with 12 Python pins and 6 npm pins, with a commit on `main` before each run. Only the GitHub API was a stub. With the rule of today, the runs 4 to 8 opened no pull request. With `conflicted` each run opened one or two, and 14 updates were merged after run 8.
- A second round of ten runs had a broken `main` in the runs 3 to 5. With `conflicted` alone, one pull request was still red in run 7. With both settings none was red after run 5, and 16 updates were merged after run 10.
- A third round used a real cap: `pydantic-ai-slim` 2.83.0 forbids `fastmcp` 4.2.11, and 2.84.0 allows it. The update of `pydantic-ai-slim` was merged in run 5. The red branch of `fastmcp` stayed as it was in the runs 6 to 11, also after a tick of its own box in the Dependency Dashboard in run 10. On a copy a person deleted the branch before run 10. That run made it again and green, and run 11 opened its pull request.
- `renovate-config-validator --strict` accepts the file.

## Existing Tool Considered

`rebaseWhen` and `keepUpdatedLabel` are settings of Renovate. The change builds no code and deletes no internal code.
