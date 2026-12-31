# Design

## Context

See proposal.md, Why. `scripts/rerun-transient.sh` reads the log of each failed job with one
`gh api` call and the annotations with a second, and `classify` decides the cause of each job from the
text on standard input. The script sends the requests only after it judged each failed job, and it exits
with `leave` at the first job whose cause is not temporary. The workflow job has the time limit 5 minutes
and the step that runs the script has 3 minutes.

## Goals / Non-Goals

**Goals:**

- The log of a failed job reaches `classify` also when it holds terminal escape sequences.
- A log request that `gh` refuses for a reason other than an absent or an expired log shows its reason
  and the job it belongs to.
- A registry fault waits once per run, before the new attempt, and only for that cause.
- A value of the wait that is not a number of seconds, and a pull request that changed during the wait,
  start no new attempt.
- `tests/test-rerun-transient.sh` stays offline and finishes in seconds.

**Non-Goals:**

- A second new attempt, or any state between runs: GitHub still counts the attempts of a run.
- A change of the causes that are not a registry, such as the message of another tool.
- A retry of a single `gh` request.

## Decisions

- **`--allow-escape-sequences` on the per-job log request.** `classify` already strips
  `ESC[...m` sequences with `sed`, so the log needs no other change. Rejected: `gh run view
  --log-failed`, because it reads the whole log archive of the run and drops the annotation fallback of
  a job that has no log.
- **A failed log request with `HTTP 404` or `HTTP 410` keeps the annotation, and another message leaves
  the run.** The script keeps the exit status and the standard error of the log request. A job that
  never started, whose runner went away, or whose log expired has no log, and the real `gh` then writes
  `gh: HTTP 404` and exits 1. So a failed request whose message holds `HTTP 404` or `HTTP 410` keeps
  the annotation of the job as the cause, as the acceptance case of the time limit needs. A failed
  request with another message prints `Left as it is: <job>: <message of gh>` and exits through `leave`,
  so the run stays as it is and the summary gets the line too. The stub `gh` writes the same
  `gh: HTTP 404` message when the job has no log, so the test keeps the rule of the real tool. Rejected:
  an empty standard error as the test of an absent log, because the real `gh` always writes a message
  and the script would then leave each run that has a job with no log. Rejected: leave the run for
  every failed log request, because that drops the annotation fallback of a job that never started.
- **The wait is the longest wait of the run, taken once, before the first request that writes.** The
  script notes that a job has the registry cause while it loops over the failed jobs, and it waits after
  the loop and before the `rerun-failed-jobs` request. A run whose every failed job names another
  temporary cause waits no time. `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` replaces the 300 seconds when it
  is set; a value of 0 sleeps no time, so the offline test sets 0 and the script needs no branch for
  tests. A value that is not a whole number of seconds prints the name of the variable and the value and
  leaves the run, so a typo cannot start a new attempt with no wait. Rejected: a value that is not a
  number sleeps no time, because a typo then disables the wait without an error, and rejected: a
  fallback to 300 seconds, which hides the typo. Also rejected: a hard-coded `sleep 300`, which makes
  the offline test take 5 minutes per registry case, and rejected: a wait in the workflow step, which
  cannot know the cause.
- **The script checks the pull request again after the wait.** The wait can last 5 minutes, and the
  pull request can get a new commit or close in that time. So after the wait and before the request to
  `rerun-failed-jobs`, the script reads the pull request again and repeats the check of its state and
  its head commit, and leaves the run when that check fails. The stub counts the reads of the pull
  request and answers the second read from a second file, so one case proves that a newer commit stops
  the request. Rejected: a single check before the wait, which a change of the pull request during the
  wait makes stale.
- **The workflow raises both time limits.** The step goes to 8 minutes and the job to 10, so a wait of
  5 minutes leaves 3 minutes for the requests, the time the step has today, and the job keeps its margin
  above the step. Rejected: a wait shorter than a registry outage of "some minutes" that the issue
  describes, and rejected: a job time limit left at 5 minutes, which ends the script during its wait.
- **The stub of `gh` refuses an escape sequence without the option.** The stub holds no terminal, and the
  rule of the outside tool is what the test must keep: a log file with a byte `0x1B` and a call with no
  `--allow-escape-sequences` writes the refusal of `gh` on standard error and exits 1. The existing cases
  have no `0x1B` byte in their log files, so only the new colored case depends on the option. Rejected: a
  stub that always answers, which would pass on the script before the change.
- **The stub `sleep` records its argument in the file of the calls.** One file holds `write <path>` and
  `sleep <seconds>` in order, so one comparison shows the wait, its value and that it came before the
  request. Rejected: a second file, which does not show the order between the wait and the request.

## Risks / Trade-offs

- [A `gh` error on one log leaves a run that another attempt could fix] → the output and the summary of
  the job name the job and the message of `gh`, so an agent reads the cause and starts the run.
- [A typo in the override of the wait leaves a run] → the output and the summary name the variable and
  the value, so an agent corrects the value and starts the run.
- [The job holds a runner for 5 more minutes] → only for a run whose failed jobs have the registry
  cause, and the job keeps its limit of 10 minutes.
- [The registry outage can last longer than 5 minutes] → a run still gets one new attempt and stays
  failed; a second attempt or a state is out of scope.
- [The stub `gh` refuses a log in a way that the real `gh` does not] → the refusal text is the one the
  issue quotes from `gh` for the log of `Static Analysis`, and `gh: HTTP 404` is the message the issue
  quotes for a job that has no log.

## Open Questions

- None. The message of `gh` is printed as it comes, so a later change of its text needs no change here.
