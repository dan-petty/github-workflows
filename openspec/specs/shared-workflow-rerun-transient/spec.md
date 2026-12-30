# shared-workflow-rerun-transient Specification

## Purpose

The reusable workflow `rerun-transient.yml` gives each repository one job that runs the failed jobs of a pull request again, one time, when the logs show that the cause is outside the change.

## Requirements

### Requirement: A run gets at most one new attempt
The script SHALL ask GitHub to run the failed jobs of a run again only when the run is a first attempt, is of the event `pull_request`, and is of the latest commit of an open pull request of the same repository.

#### Scenario: A second attempt fails
- **WHEN** `scripts/rerun-transient.sh --apply` gets a run with `run_attempt` equal to 2
- **THEN** it sends no request that writes, and exits 0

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
