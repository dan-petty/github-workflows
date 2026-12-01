# Proposal: share the path filter as a reusable workflow

## Why
Six repositories of dan-petty run dorny/paths-filter in a job of their own (#83). Each copy repeats the same rules for the event: a pull request reads the files through the API, a push reads them with git in a checkout of 20 commits, and a manual run skips the job or reports each filter as true. Each copy also repeats the permissions, the checkout and the list of outputs. The owner rule is that each workflow that runs an external action lives in this repository.

## What Changes
- The new reusable workflow `changes.yml` runs one job `Changes`. It takes the inputs `filters` (YAML text), `predicate-quantifier`, `all-when-not-pull-request`, `fetch-depth` and `runs-on`, and gives the output `changes`: one JSON object that maps each filter name to a boolean. A caller reads one filter with `fromJSON(needs.<job>.outputs.changes).<filter>`.
- The workflow holds the rules for the event. A pull request uses the API and no checkout. A push and a merge group use git with the history of `fetch-depth`. Each other event, and a push or merge group with `all-when-not-pull-request`, gives each filter as true. So no caller needs a condition for a manual run.
- When the job fails, the output is `{}`, so each filter reads as null and a job with the condition `fromJSON(...).<filter>` is skipped.
- `ci.yml` calls the workflow in the job `changes`, in place of the job that ran the action. The conditions of the check jobs read the output. Two fixture calls and the job `changes-output` compare the output with the result of the event (`tests/test-changes-output.sh`). The gate needs the three new jobs.
- `tests/test-changes-steps.sh` runs the scripts of the two steps of the workflow with no runner. The README describes the workflow, its inputs, its output and a caller.

## Capabilities
- `shared-workflow-changes` (new): the reusable workflow, its inputs, its output and its self-call.
- `ci-check-names` (modified): the gate scenario names no job with no condition.

## Impact
- No current caller changes behavior, because no caller calls the workflow. The change adds a workflow, so its type is `feat`.
- The check of this repository `Changes` becomes `Changes / Changes`. No ruleset requires it: the ruleset `main` requires `CI gate` and the title check.
- A caller that moves its job `changes` here changes its conditions from `needs.changes.outputs.<filter> == 'true'` to `fromJSON(needs.changes.outputs.changes).<filter>`, and drops the condition for the manual run. The README lists the steps. Those changes are changes of the callers, after the release.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01.
- dorny/paths-filter v4.0.3, `action.yml` and `src/main.ts`: a pull request event reads the API when a token is set; a push reads `before..after` with git; `base: HEAD` compares only uncommitted files, so the action lists no file and still sets one output for each filter, with `<filter>_count`, and the output `changes`.
- Run on real commit ranges with the real step scripts of the workflow and the action of the commit above: 12 pushes of dan-petty/infra give the same filters as the action alone (the `changes` list of the action equals the filters that are `true`), with file counts equal to `git diff --name-only`; 8 pull request ranges of dan-petty/homelab give the same result with and without `all-when-not-pull-request`; a manual run, a schedule and a push with `all-when-not-pull-request` give each filter as `true`; the quantifier `every` gives the fixture result; the value `bogus` fails the step.
- The REST API path of a pull request ran with no checkout against a local stand-in of the API that served the real file lists of 8 pull requests of dan-petty/infra: the filters equal an independent glob match of those files. A push of a tag, a first push and a force-push were run with the action too: the tag compared with the default branch, so the workflow gives each filter as `true` for a tag, and a `before` commit that is not in the history fails the job.
- Not run here: the live API with a token and the reading of the output by a caller. The self-call in `ci.yml` is their check, after the push.
- A skipped job gives an empty output, and `fromJSON('')` is an error (actions/runner#2424, community discussion 123803), so a caller puts no condition on its calling job.
- GitHub documents `jobs.<job_id>.outputs` and `on.workflow_call.outputs` with expressions, and `fromJSON` in an `if` condition. `mise exec -- actionlint` accepts the calls and the conditions of `ci.yml`.

## Existing Tool Considered
[dorny/paths-filter](https://github.com/dorny/paths-filter) does the file matching and stays. [tj-actions/changed-files](https://github.com/tj-actions/changed-files) was rejected: the maintainers had a supply-chain compromise in 2025, and the repository already pins dorny/paths-filter. The workflow builds no matching: it adds the rules of the event, the checkout and one JSON output around the action, about 30 lines of shell and expressions. The change deletes the job `changes` of `ci.yml` that ran the action, and the condition for a manual run in five conditions of `ci.yml`.
