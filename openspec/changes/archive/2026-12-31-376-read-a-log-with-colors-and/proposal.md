# Proposal: Read a colored job log and wait for a registry

## Why

`scripts/rerun-transient.sh` calls `gh api "repos/$repository/actions/jobs/$id/logs" 2>/dev/null || true`,
and `gh api` refuses a reply that holds terminal escape sequences unless the call passes
`--allow-escape-sequences`. The `2>/dev/null` hides that error, so the script reads only the annotation
`Process completed with exit code 1.` and answers `unknown` (#376). In the registry outage of
2026-12-31 from 16:28 to 16:36 UTC, three of the four failed runs of dan-petty/devops-cli#12307 stayed
failed until an agent started them about an hour later, and the one run that started again at 16:32 UTC
failed in the same minute, because the outage lasts some minutes and a run gets only one new attempt.
The pattern of a container registry in the script also misses the message of Trivy for a layer that the
registry does not serve.

## What Changes

- Each job log request passes `--allow-escape-sequences`. The script keeps removing the escape sequences
  in `classify` before it searches the lines.
- When a job log request fails with a message of `gh` that names neither `HTTP 404` nor `HTTP 410`, the
  script prints the name of the job and that message, and leaves the run as it is. A failed request
  with `HTTP 404` or `HTTP 410` keeps the annotation fallback for a job that never started, whose runner
  went away, or whose log expired.
- The cause `a container registry did not answer` also matches `BLOB_UNKNOWN: blob unknown to registry`.
- The script waits 300 seconds before it starts the new attempt when any failed job has the cause of a
  container registry. It reads the wait from `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` when that variable
  is set. A value that is not a whole number of seconds prints the name of the variable and the value
  and leaves the run. Another temporary cause waits no time.
- After the wait, and before the request that writes, the script checks again that the pull request is
  open and that the run belongs to its newest commit, and leaves the run when that check fails.
- `.github/workflows/rerun-transient.yml` gives its job and its step time limits above the wait: the step
  `Run the failed jobs again when the cause is temporary` goes from 3 to 8 minutes and the job from 5 to
  10, because a step of 3 minutes ends the script during a wait of 5 minutes.
- `tests/test-rerun-transient.sh` gets a stub `gh` that refuses a log with an escape sequence when the
  call has no `--allow-escape-sequences` and writes `gh: HTTP 404` on standard error for a job with no
  log, a stub `sleep` that records its argument, and one case for each requirement of the delta.
- `README.md` names the missing-layer cause and the wait in the section `### rerun-transient.yml`.
- `tests/test-rerun-transient.sh` is a behavior test of the script; it runs no test of the text of the
  README and no test that reads the time limits of the workflow file. The proof of the workflow change is
  the linter command of the repository.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-rerun-transient`: the script reads a colored log, names a log it cannot read,
  recognizes a missing registry blob, waits after a registry fault, and checks the pull request again
  after the wait.

## Impact

- Each repository that calls `rerun-transient.yml` gets the longer time limits with the next release of
  the workflow; no caller changes.
- The longest run of the job grows by 5 minutes, only for a run whose failed jobs have a registry cause.
- No new permission, input, secret or dependency. `gh` of the devtools image, and of the GitHub-hosted
  runner, holds `--allow-escape-sequences`.
- No internal code is deleted: the script, the workflow and their test stay.

## Feasibility

- `gh api --help` of gh 2.108.0 prints
  `--allow-escape-sequences[=true|false]   Allow printing terminal escape sequences`, and the issue
  quotes the refusal of the same tool for the log of `Static Analysis`: `the response contains terminal
  escape sequences; pass --allow-escape-sequences to output it anyway`.
- The issue quotes the answer of the same tool for the log of a job that has no log: it writes
  `gh: HTTP 404` on standard error and exits 1. So the rule keys on the message, and the stub `gh`
  writes the same message, so the offline test does not pass a rule that the real tool breaks.
- `scripts/rerun-transient.sh` line 143 is the log request with `2>/dev/null || true`, line 62 removes
  the escape sequences in `classify`, and line 50 is the registry pattern with no `BLOB_UNKNOWN`.
- `.github/workflows/rerun-transient.yml` sets `timeout-minutes: 5` on the job and `timeout-minutes: 3`
  on the step that runs the script, so a wait of 300 seconds needs both raised; the change does that.
- `--classify` is the proof of each pattern and runs offline on a saved log. The wait and the unreadable
  log need a stub `gh` and a stub `sleep`, which `tests/test-rerun-transient.sh` already gives for `gh`.
- Not proven before the merge: the real `gh` of the runner image and a live registry outage of some
  minutes. A dry run after the release shows the wait in the log of the job.

**Premise verdict:** holds

## Existing Tool Considered

- The alternatives check of 2026-12-31 gives the verdict none and finds no tool. The work stays in
  `scripts/rerun-transient.sh`: a `gh` flag, one pattern and one wait.
- `gh run view --log-failed` gives the logs of the failed steps, but it reads the full log archive of the
  run, so it replaces the per-job endpoint and the annotation fallback of a job with no log for no gain.
- Cost of the in-house change: about 600 tokens to build, 150 to keep, 150 to fix, and less than one hour
  of elapsed work. It deletes no internal code.
