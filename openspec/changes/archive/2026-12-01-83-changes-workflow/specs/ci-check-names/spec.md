## MODIFIED Requirements

### Requirement: One gate check reports the result of each check job
The job `gate` of `.github/workflows/ci.yml` SHALL report the check `CI gate` on each run. It SHALL need the job `changes` and each job that runs or calls a check, and run with `if: always()`. It SHALL fail when a job that it needs fails or is cancelled, or when a job with no condition is skipped. It SHALL succeed when each job that it needs succeeded, or has a condition and was skipped.

#### Scenario: A needed job fails
- **WHEN** a job that the job `gate` needs fails or is cancelled
- **THEN** the live check of the run gives the check `CI gate` the conclusion `failure`

#### Scenario: A pull request changes only a Markdown file
- **WHEN** a pull request changes only a Markdown file
- **THEN** the live check of the run gives the jobs that a path filter skips the conclusion `skipped`, and the check `CI gate` the conclusion `success`

#### Scenario: The jobs with no condition
- **WHEN** the step of the job `gate` writes its log
- **THEN** the live check of the log shows each job with no condition as required to succeed, and each job with a condition as required to succeed or be skipped
