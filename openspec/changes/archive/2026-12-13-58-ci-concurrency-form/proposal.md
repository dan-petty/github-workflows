# Proposal: #58

## Why

Issue #58: the library states no standard `concurrency` block for the CI workflow of a repository, so each repository writes its own. `README.md`, "Call the reusable workflows", gives concurrency rules only for the calls of `release.yml` and `pr-title.yml`. A reusable workflow cannot give this block, because it belongs to the workflow of the caller. The result is a repeated defect: a CI workflow that puts the push runs of `main` into one group with `cancel-in-progress: true` cancels an older push run when a newer push arrives (#52, dan-petty/infra#296).

## What Changes

- `README.md`, "Call the reusable workflows": a new text after the `pr-title.yml` paragraph states the `concurrency` block for a CI workflow that runs on pull requests and on pushes to `main`, the reason for a group per push run (`github.run_id` is unique to each run, so a newer push does not cancel an older run), and the case that needs another group: a workflow whose tag, scheduled or manual runs change one resource of a ref (`image.yml` of dan-petty/devtools) uses one group per ref with `cancel-in-progress: false`.
- `specs/ci-concurrency/spec.md` of this change: a delta that creates the capability `ci-concurrency` with 3 requirements, each proven by a `grep` command on `README.md`.
- The template renders no CI workflow, so no template file changes. `.github/workflows/ci.yml` already uses the form.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `ci-concurrency`: the `concurrency` block that `README.md` states for a CI workflow, the reason for it, and the case that needs another group.

### Modified Capabilities

None.

## Impact

- `README.md` only. No workflow input, template question or output changes, so the change is a `docs` change and no consumer must follow it.

## Feasibility

- The premise holds at `origin/main`: `git grep -n 'concurrency' README.md` prints the rules of `release.yml` and `pr-title.yml` only, and `ls templates/repository/.github/workflows` lists `pr-title.yml.jinja` and `release.yml.jinja` only, so the template renders no CI workflow.
- `.github/workflows/ci.yml` lines 24-27 already hold the form that the README states.
- The first check fails on the base commit: `bash` with the 8 `grep -F -q` commands of the scenarios exits 1 on the base commit, and exits 0 with the new text.
- No open pull request covers #58: `devops gh pr list --state open` lists one pull request, a Renovate update.

## Existing Tool Considered

The `concurrency` key of GitHub Actions covers the need ([GitHub docs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)). The alternatives check of the issue records `not-applicable`. The change builds no code: it adds no tool and deletes no internal code.
