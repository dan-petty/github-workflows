# Design

## Context
A ruleset requires a check by its name. GitHub names the check of a call of a reusable workflow in one way when it runs and in another way when it is skipped, and a job that a path filter skips passes a required check. One job that needs the check jobs and always runs gives one stable name for all of them.

## Decisions
**One job `gate`, name `CI gate`, with re-actors/alls-green.** It gets `jobs: ${{ toJSON(needs) }}` and `permissions: {}`. `allowed-skips` names `changes` and each job that has a condition. A manual run skips `changes`. `private-data` and `workflows` have no condition, so a skip of one of them is a failure.

**`gate` needs `changes` and `k8s-validate`, not `k8s`.** The job `k8s` only reports the results of these two jobs, so the gate reads the results at their source.

**The job `k8s` stays, with alls-green in place of its Bash code.** The ruleset of the repository requires the name `K8s`. A required check that no job reports blocks each pull request.

**`tests/test-ci-check-names.sh` goes away.** Seven of its eight cases ran the Bash script of the gate step, which no longer exists: on the changed workflow, the test fails. The other case reads values of the workflow, which `openspec/config.yaml` does not take as a proof.

Rejected alternatives:
- Keep the Bash `case` and add a second one for `CI gate`: the issue asks for the open tool, and each script needs its own test.
- Delete the job `k8s` now: `GET /repos/dan-petty/github-workflows/rulesets/28268030` requires `K8s`.
- Name `private-data` and `workflows` in `allowed-skips`: no condition can skip them, so a skip shows a fault.
- A new test that compares `needs` of `gate` with the jobs of the workflow: `openspec/config.yaml` does not take a test that reads a value of a workflow as proof.

## Risks
- A new check job that is not in `needs` of `gate` is not required. The comment of the job and `README.md`, "Checks", tell the author to add it.
- A pull request that removes a job from `ci.yml` and from `needs` of `gate` passes the gate. With a ruleset that names each check, the missing check blocked the pull request. One gate for all jobs has this property. The diff of `ci.yml` shows the removal to the person who merges.
- `devops repos onboard` of devops-cli adds a required check to a ruleset and keeps the live ones, so a person removes the old names.
