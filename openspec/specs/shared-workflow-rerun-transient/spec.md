# shared-workflow-rerun-transient Specification

## Purpose

The reusable workflow `rerun-transient.yml` gives each repository one job that runs the failed jobs of a pull request or of a push to the default branch again, one time, when the logs show that the cause is outside the change.

## Requirements

### Requirement: A run gets at most one new attempt
The script SHALL ask GitHub to run the failed jobs of a run again only when the run is a first attempt, and is of the latest commit of an open pull request of the same repository or of a push to the default branch.

#### Scenario: A second attempt fails
- **WHEN** `scripts/rerun-transient.sh --apply` gets a run with `run_attempt` equal to 2
- **THEN** it sends no request that writes, and exits 0

#### Scenario: A push to the default branch fails for a temporary cause
- **WHEN** `scripts/rerun-transient.sh --apply` gets the first attempt of a run of the event `push`, whose branch is the default branch and whose commit is the newest commit of that branch, and each failed job has a temporary cause
- **THEN** it sends one request to `rerun-failed-jobs` and no comment, and the summary names each job and its cause

#### Scenario: A push that the script leaves
- **WHEN** the run of the event `push` is of another branch, or the default branch has a newer commit
- **THEN** the script sends no request that writes, and exits 0

### Requirement: Each failed job needs a temporary cause
The script SHALL leave a run when one failed job, other than a gate job, shows a failed test or policy, a job that GitHub did not start, or no known cause. A failed test or policy SHALL win over the text of a network error.

#### Scenario: A test prints a network error
- **WHEN** the lines before the error hold `Connection reset by peer` and `FAILED (failures=1)`
- **THEN** `--classify` prints `change`

#### Scenario: Each failed job has a temporary cause
- **WHEN** the one failed job that is no gate has a failed schema download in its log
- **THEN** the script sends one request to `rerun-failed-jobs` and one comment

### Requirement: The job runs no code of the pull request
The workflow SHALL check out only the script of its own commit, and the comment SHALL hold the names of the jobs in code spans and fixed words, with no text of a log.

#### Scenario: The workflows are valid
- **WHEN** `zizmor --offline .github/` and `tests/test-rerun-transient.sh` run
- **THEN** both commands exit 0

### Requirement: Read a colored job log
The script SHALL request each job log with the GitHub CLI option that permits terminal escape
sequences, and SHALL remove the escape sequences before it searches the lines.

#### Scenario: A colored log that the stub refuses without the option
- **WHEN** the stub `gh` of `tests/test-rerun-transient.sh` rejects a job log that holds a terminal
  escape sequence unless the call includes `--allow-escape-sequences`, and the test runs the case of a
  temporary cause whose log has colors
- **THEN** the script reads the log, prints the temporary cause, sends the request to
  `rerun-failed-jobs`, and `tests/test-rerun-transient.sh` exits 0

### Requirement: Recognize a missing registry blob
The temporary-cause matcher SHALL treat `BLOB_UNKNOWN: blob unknown to registry` as the cause
`a container registry did not answer`.

#### Scenario: Trivy reports a missing blob
- **WHEN** `scripts/rerun-transient.sh --classify` reads a log that holds
  `BLOB_UNKNOWN: blob unknown to registry` and `##[error]Process completed with exit code 1.`
- **THEN** it prints `temporary a container registry did not answer`

### Requirement: Report an unreadable job log
The script SHALL keep the annotation of the job as its cause when a job log request fails with `HTTP
404` or `HTTP 410` in the message of `gh`, because the job has no log or its log expired. When a job
log request fails with a different message, the script SHALL print the name of the job and the message
of `gh`, and SHALL leave the run as it is.

#### Scenario: The log request returns an error
- **WHEN** the stub `gh` fails the log request of a failed job with the message `gh: HTTP 500`, and
  `tests/test-rerun-transient.sh` runs the script with `--apply`
- **THEN** the output holds the name of the job and the message `gh: HTTP 500`, and the stub records no
  request that writes

#### Scenario: The job has no log
- **WHEN** the stub `gh` fails the log request with `gh: HTTP 404` and gives the annotation
  `The job has exceeded the maximum execution time of 6m0s`
- **THEN** the script sends the request to `rerun-failed-jobs`, because the annotation shows a
  temporary cause

#### Scenario: The log of the job expired
- **WHEN** the stub `gh` fails the log request with `gh: HTTP 410` and gives the annotation
  `The self-hosted runner lost communication with the server.`
- **THEN** the script sends the request to `rerun-failed-jobs`, because the annotation shows a
  temporary cause

### Requirement: Wait after a registry fault
The script SHALL wait 300 seconds before it starts a new attempt when any failed job has the cause of a
container registry. The workflow SHALL set the time limit of its job and of its step above that wait.

#### Scenario: The default registry wait
- **WHEN** a case with a registry cause runs with a stub `sleep` on `PATH` and without
  `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS`
- **THEN** the stub records one call with 300 seconds before the request to `rerun-failed-jobs`

#### Scenario: The workflow gives the wait room
- **WHEN** `actionlint` and `yamllint --strict` run on `.github/workflows/rerun-transient.yml`
- **THEN** both commands exit 0

### Requirement: Override the registry wait
The script SHALL read the wait from `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` when that variable is set.
The script SHALL print the name of the variable and its value, and SHALL leave the run as it is, when
the value is not a whole number of seconds.

#### Scenario: The test sets the wait to zero
- **WHEN** a case with a registry cause sets `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=0`
- **THEN** the stub `sleep` records zero seconds or no call, and the script sends the request to
  `rerun-failed-jobs`

#### Scenario: The value is not a number of seconds
- **WHEN** a case with a registry cause sets `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=5m`
- **THEN** the output holds the name `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` and the value `5m`, the stub
  `sleep` records no call, and the stub records no request that writes

### Requirement: Check the pull request again after the wait
The script SHALL check again, after the wait and before it asks GitHub to run the failed jobs again,
that the run is a first attempt and that it belongs to the newest commit of its open pull request or of
the default branch. The script SHALL leave the run as it is when that check fails.

#### Scenario: A newer commit arrives during the wait
- **WHEN** the stub `gh` answers the second read of the pull request with a newer commit than the head
  of the run, and a case with a registry cause runs the script with `--apply`
- **THEN** the stub `sleep` records one call, and the stub records no request that writes

#### Scenario: A newer push arrives during the wait
- **WHEN** the stub `gh` answers the second read of the default branch with a newer commit than the head
  of the run, and a push with a registry cause runs the script with `--apply`
- **THEN** the stub `sleep` records one call, and the stub records no request that writes

### Requirement: Do not wait for other temporary causes
The script SHALL start the new attempt with no wait when every failed job has a temporary cause other
than a container registry fault.

#### Scenario: A schema download fault
- **WHEN** the failed job has the cause `a schema download failed`, and `tests/test-rerun-transient.sh`
  runs the script with `--apply` and a stub `sleep` on `PATH`
- **THEN** the stub `sleep` records no call, and the script sends the request to `rerun-failed-jobs`
