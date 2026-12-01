## REMOVED Requirements

### Requirement: A job that always runs reports a conditional reusable workflow call
**Reason**: The job `gate` needs each job of `ci.yml` that calls a reusable workflow, and the job `changes`, and it runs with `if: always()`. A second gate job reports the same results, and no ruleset requires it.
**Migration**: Read the check `CI gate` in place of the check `K8s`. The requirement "One gate check reports the result of each check job" covers a validation that runs, is skipped, fails or is cancelled.
