# Proposal: delete the jobs that the shared lint replaces

## Why
The job `workflows` of `ci.yml` calls `lint.yml`, which runs actionlint, shellcheck and zizmor on each event (#51). The jobs `actionlint` and `shellcheck` and the zizmor step of the job `YAML` ran the same linters a second time. The job `K8s` only reported the results of the jobs `changes` and `K8s run`, which the check `CI gate` also needs. The ruleset `main` of the repository requires none of these checks.

## What Changes
- `.github/workflows/ci.yml` loses the jobs `actions`, `shell` and `k8s`, and the zizmor step and the zizmor install of the job `yaml`.
- The job `changes` loses the filters and the outputs `actions` and `shell`.
- The job `gate` loses `actions` and `shell` in `needs` and in `allowed-skips`.
- `README.md` names no deleted job: the checks table, the example of a gate job and the text about zizmor.
- Rule 9 of `AGENTS.md` names `CI gate` in place of `K8s`.
- The comment of `.github/zizmor.yml` names the run of `lint.yml`.
- No test reads the workflow: `openspec/config.yaml` takes a validator command or a live check as the proof of a workflow scenario.

## Capabilities
- `ci-check-names` (changed): the requirement of a second gate job for a conditional reusable workflow call goes away. The requirement of the check `CI gate` covers the same results.

## Impact
- The checks `K8s`, `actionlint` and `shellcheck` no longer report. The ruleset requires none of them, so the change needs no ruleset step.
- The checks `Workflows / Lint` and `CI gate` keep their names. `Workflows / Lint` has no condition, so each pull request runs each linter.
- No reusable workflow, template file or input changes, so no caller changes, and the type `ci` makes no release.
- The concurrency group of `ci.yml`, which cancels push runs of `main`, is a different defect (#52).
- The change gives the line of rule 9 that #43 asks for. The live check of #43 stays open, because its pull request must change only a Markdown file.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01:
- `GET /repos/dan-petty/github-workflows/rulesets/28268030` requires only `CI gate` and `PR title / Semantic PR title`, each from integration 15368. It is the one ruleset of the repository, and `main` has no branch protection.
- `.github/workflows/ci.yml` of `main` at 1a71dc5: the job `actions` installs and runs actionlint, and the job `shell` installs and runs shellcheck. Neither job has a step that tests code of the repository, so no step moves to another job.
- `.github/workflows/lint.yml` at 1a71dc5 runs actionlint on the workflows, shellcheck on the files of `git ls-files -z '*.sh'` and zizmor on `.github/`, which holds `.github/workflows/`.
- The log of job 142237017755 (`Workflows / Lint` of pull request #44) shows that the job checks out the merge commit of the pull request for `mise.toml` and `mise.lock`. So a pull request that changes the version of a linter runs the new version. Its zizmor step reports "4 ignored, 2 suppressed", as the local command `mise exec -- zizmor --offline .github/` does, so the run reads `.github/zizmor.yml`.
- The job `gate` of `ci.yml` needs `changes` and `k8s-validate`, with the action and the allowed skips that the job `k8s` used.

## Existing Tool Considered
The reusable workflow `lint.yml` of this repository, with actionlint, shellcheck and zizmor, is in use since #21. re-actors/alls-green judges the job `gate` since #8. The change builds nothing. It deletes three jobs, one step, two path filters and two job outputs.
