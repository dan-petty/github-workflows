## ADDED Requirements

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
The script SHALL print the name of the job and the error message of `gh`, and SHALL leave the run as it
is, when a job log request fails with an error message. A request that fails with no message SHALL keep
the annotation of the job as its cause.

#### Scenario: The log request returns an error
- **WHEN** the stub `gh` fails the log request of a failed job and writes a message on standard error,
  and `tests/test-rerun-transient.sh` runs the script with `--apply`
- **THEN** the output holds the name of the job and the message of `gh`, and the stub records no request
  that writes

#### Scenario: The job has no log
- **WHEN** the stub `gh` fails the log request with no message and gives the annotation
  `The job has exceeded the maximum execution time of 6m0s`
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

#### Scenario: The test sets the wait to zero
- **WHEN** a case with a registry cause sets `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=0`
- **THEN** the stub `sleep` records zero seconds or no call, and the script sends the request to
  `rerun-failed-jobs`

### Requirement: Do not wait for other temporary causes
The script SHALL start the new attempt with no wait when every failed job has a temporary cause other
than a container registry fault.

#### Scenario: A schema download fault
- **WHEN** the failed job has the cause `a schema download failed`, and `tests/test-rerun-transient.sh`
  runs the script with `--apply` and a stub `sleep` on `PATH`
- **THEN** the stub `sleep` records no call, and the script sends the request to `rerun-failed-jobs`
