## MODIFIED Requirements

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
