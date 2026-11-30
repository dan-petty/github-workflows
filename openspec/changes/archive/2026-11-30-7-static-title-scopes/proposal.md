# Proposal: pass static title scopes from the Copier answers

## Why
The job of `pr-title.yml` builds the scope list at run time: it checks out the labels file of the caller and its own commit, installs mise and yq, and `scripts/pr-title-scopes.sh` reads the `scope/*` labels (#7). The repository template writes those labels from the answer `scopes`, so the script reads at run time a list that the template wrote at render time. The job also checks the commit subject of a pull request with one commit, which guards the squash setting `COMMIT_OR_PR_TITLE`. The settings baseline of the template sets `PR_TITLE`, where the squash subject is the pull request title.

## What Changes
- **BREAKING**: `pr-title.yml` takes the required input `scopes`, one scope on each line, and passes it to action-semantic-pull-request. The job checks out no file and asks only for `pull-requests: read`.
- **BREAKING**: the job no longer checks the commit subject of a pull request with one commit (`validateSingleCommit`), and no input turns the check on. A caller sets `squash_merge_commit_title` to `PR_TITLE`.
- The title caller of the repository template passes the scopes of the answer `scopes` and `ci`, `deps`, `docs`, `main` and `spec`, and passes `runs-on: ${{ vars.RUNNER }}`.
- `.github/workflows/pr-title-caller.yml` lists `ci`, `deps`, `docs`, `main` and `spec`.
- `scripts/pr-title-scopes.sh`, `tests/test-pr-title-scopes.sh`, their step and filters of `ci.yml` and the actionlint ignore of `pr-title.yml` are deleted.
- `release-please-config.json` sets `bump-minor-pre-major`, so a breaking change before `v1.0.0` releases the next minor version.
- `README.md`, `templates/README.md`, the help of the question `scopes` and the comments of the labels files and of `mise.toml` describe this state.

## Capabilities
- `pr-title-scopes` (changed): a caller gives the scopes, the template writes them from the answers, and the check reads the title only.
- `reusable-workflow-runner` (changed): the title caller of the template passes the variable `RUNNER`.

## Impact
- The check keeps the name `PR title / Semantic PR title`, so no ruleset changes.
- A rendered repository takes the change with `copier update`, which moves the pin and writes the two inputs in one commit.
- A caller that a person wrote must add `scopes` in the change that moves its pin. Without it, the workflow does not start. `.github/workflows/pr-title-caller.yml` of dan-petty/infra is such a caller. Renovate moves its pin, and the ruleset of that repository requires the check, so that pull request cannot merge before the caller passes `scopes`.
- A repository with Copier answers and a title workflow of its own, such as dan-petty/devops-cli, must put each of its scopes into the answer `scopes` in the change that moves the check to this workflow. That answer is empty today, so the rendered caller accepts only `ci`, `deps`, `docs`, `main` and `spec`.
- A caller with `squash_merge_commit_title` `COMMIT_OR_PR_TITLE` loses the check of the commit subject.
- A change of a labels file by hand no longer changes the scopes of the check.
- The release is `v0.4.0`.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30:
- action-semantic-pull-request at its pinned commit 66e7292: `src/ConfigParser.js` splits `scopes` at each new line and drops each empty line. `src/parseConfig.js` reads `scopes` and `validateSingleCommit` only when the value is not empty. `src/validatePrTitle.js` refuses a scope only when it has a list. `src/index.js` reads the pull request, and lists its commits only with `validateSingleCommit`. The README of that commit gives the job `pull-requests: read`.
- `GET /repos/dan-petty/{repository}` of github-workflows, devcontainer-features, devtools, dotfiles, dreamscaper, vibes and infra, the public callers of the workflow, gives `squash_merge_commit_title` `PR_TITLE`.
- For devcontainer-features, devtools, dotfiles, dreamscaper and vibes, the public callers that the template rendered: `scripts/pr-title-scopes.sh` of `main` at c1a7286 on `.github/labels.yml` gives the same scopes as the caller that this change renders from their `.copier-answers.yml`. Their `pr-title.yml` and `labels.yml` equal the render of their `_commit` tag, so `copier update` replaces them with no conflict.
- dan-petty/devops-cli does not call the workflow. Its `.copier-answers.yml` holds `scopes: ''`, and the same script stops on its labels file, which holds a mapping and not a list.
- release-please v17.11.2, `src/versioning-strategies/default.ts`: a breaking change of a version below `1.0.0` gives a minor version with `bumpMinorPreMajor`, else a major version. `schemas/config.json` holds `bump-minor-pre-major`.
- [GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts#context-availability): `jobs.<job_id>.with.<with_id>` can read the context `vars`.

## Existing Tool Considered
action-semantic-pull-request (MIT), which the job already runs, takes a static list in its input `scopes`, so the change builds nothing in place of the script. commitlint `scope-enum` does the same check and adds a second tool. The change deletes `scripts/pr-title-scopes.sh`, its test, the two checkouts, the mise install and the scopes step of `pr-title.yml`.
