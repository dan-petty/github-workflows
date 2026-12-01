# ci-check-names Specification

## Purpose

The checks of `ci.yml` that a ruleset can require keep one name, whether their work runs or is skipped.

## Requirements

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
