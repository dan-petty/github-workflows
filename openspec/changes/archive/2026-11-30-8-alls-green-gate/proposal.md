# Proposal: replace the K8s gate case with alls-green

## Why
The gate job `K8s` of `ci.yml` judged the results of two jobs with its own Bash `case`, and `tests/test-ci-check-names.sh` tested that code with seven cases (#8). A ruleset also had to name each check job, so a change of the job list needed a change of the ruleset.

## What Changes
- `.github/workflows/ci.yml` gets the job `gate`, with the check name `CI gate`. It needs the job `changes` and each job that runs or calls a check, runs with `if: always()`, has no permission, and judges the results with re-actors/alls-green. A job that has a condition can be skipped. The jobs `private-data` and `workflows` must succeed.
- The job `k8s` keeps the check name `K8s` and judges its two results with re-actors/alls-green, with no Bash code.
- `tests/test-ci-check-names.sh` goes away, with its step, its path filter and the install of `yq` in the job `actions`.
- The ruleset `main` of `github/repository.yaml` requires `CI gate` and `PR title / Semantic PR title`.
- `README.md` describes the gate and the required checks.

## Capabilities
- `ci-check-names` (changed): one gate check reports the result of each check job, and the settings baseline requires it with the title check. The scenario that ran the deleted test goes away.

## Impact
- The check `CI gate` is new. Each check that the ruleset `main` of the repository requires keeps its name, so the change needs no ruleset step before it merges.
- A person sets the ruleset to `CI gate` and the title check after the merge ("Workflow follow-up" of the tasks).
- No reusable workflow, template file or input changes, so no caller changes, and the type `refactor` makes no release.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30:
- `.github/workflows/ci.yml` of `main` at 7af4331 holds a Bash `case` on the results of `changes` and `k8s-validate` in the job `k8s`.
- `GET /repos/dan-petty/github-workflows/rulesets/28268030` gives ten required checks: `Changes`, `K8s`, `K8s script`, `PR title / Semantic PR title`, `Private-data guard`, `Repository template`, `YAML`, `actionlint`, `kube-linter config` and `shellcheck`. Each of them is still a check of a job.
- The tag `v1.3.0` of [re-actors/alls-green](https://github.com/re-actors/alls-green) is the commit b5b5b37504aa4183270bd3d855c52a67f212be35. At that commit, `action.yml` runs one Python module of the action with `python` and calls no other action. With an empty `allowed-failures`, which is the default, `src/job_outcome.py` accepts `success` for each job, and `skipped` only for a job of `allowed-skips`.
- The runner image `ubuntu-26.04` has the package `python-is-python3` ([image readme](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md)), so the command `python` exists.
- A local run of the module of that commit, with the `needs` lists and the `allowed-skips` values of the changed `ci.yml`, gave the expected exit code in 41 of 41 cases. They hold a failure, a cancel and a skip of each job that `CI gate` needs, and the seven cases of the deleted test.
- The workflow of dan-petty/infra judges its gate jobs with the same action at the same commit (dan-petty/infra#280).

## Existing Tool Considered
re-actors/alls-green (BSD-3-Clause, v1.3.0, released 2026-08-22) covers the need: it fails when a needed job failed or was cancelled, and it accepts named skips. The change builds nothing. It deletes the Bash `case` of the job `k8s` and `tests/test-ci-check-names.sh`.
