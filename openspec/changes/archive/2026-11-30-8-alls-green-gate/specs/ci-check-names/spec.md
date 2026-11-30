## ADDED Requirements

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
- **THEN** the live check of the log shows `private-data` and `workflows` as required to succeed, and each other needed job as required to succeed or be skipped

### Requirement: The settings baseline requires the gate and the title check
The ruleset `main` of `github/repository.yaml` SHALL require the checks `CI gate` and `PR title / Semantic PR title`, each from the integration 15368 of GitHub Actions, and no other check.

#### Scenario: The baseline is valid
- **WHEN** `.venv/bin/check-jsonschema --schemafile templates/github-repository.schema.json github/repository.yaml` runs
- **THEN** it exits 0

#### Scenario: The ruleset of the repository
- **WHEN** a person sets the required checks of the ruleset `main` of the repository to those of the baseline
- **THEN** the live check `GET /repos/dan-petty/github-workflows/rulesets/28268030` lists the contexts `CI gate` and `PR title / Semantic PR title`, and no other context

### Requirement: A job that always runs reports a conditional reusable workflow call
For each job of `.github/workflows/ci.yml` that has a condition and calls a reusable workflow, another job SHALL need it, run with `if: always()`, and report a check with one name. That job SHALL fail when the call or the job `changes` ends with a result other than success or skipped.

#### Scenario: The validation runs
- **WHEN** a pull request changes the Kubernetes files and the validation succeeds
- **THEN** the check `K8s` reports success

#### Scenario: The validation is skipped
- **WHEN** a pull request changes no Kubernetes file
- **THEN** the check `K8s` reports success

#### Scenario: The validation fails or is cancelled
- **WHEN** the validation or the job `changes` fails or is cancelled
- **THEN** the check `K8s` fails

## REMOVED Requirements

### Requirement: A conditional reusable workflow call reports one check name
**Reason**: Its scenario "A call with no reporting job" ran `tests/test-ci-check-names.sh`, which no longer exists.

**Migration**: The requirement "A job that always runs reports a conditional reusable workflow call" holds the same rule and its other scenarios.
