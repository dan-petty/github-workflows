# Proposal: #54

## Why

Issue #54: the repository template renders no `.gitignore`. A repository that `devops repos onboard` creates thus ignores neither `.venv/` nor `.data/`. On 2026-11-30, `dan-petty/devcontainer-features` listed `.data/` as untracked after `devops roadmap intake`, because its `.gitignore` did not list the folder.

## What Changes

- `templates/repository/.gitignore`: a plain file with the lines `.data/` and `.venv/`. Copier copies a file with no suffix `.jinja` as it is.
- `copier.yml`: `.gitignore` joins `_skip_if_exists`, so the repository owns the file after the first copy. `copier update` and `copier recopy --overwrite` then keep each entry that the repository adds.
- `templates/README.md`: a row for `.gitignore` in "Files", and the file in the list of "Owners".
- `tests/test-repository-template.sh`: `.gitignore` in the lists `common` and `kept`, a case for the two lines, a case that `git status --short` lists no path under `.data/` in a render, and `.env` that stays after an update.
- `specs/template-gitignore/spec.md`: a new capability with 3 requirements.
- `specs/template-file-owners/spec.md`: a delta that moves the owner requirement from six files to seven.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `template-gitignore`: the `.gitignore` that the repository template renders.

### Modified Capabilities

- `template-file-owners`: the repository owns `.gitignore` after the first copy.

## Impact

A new file in each new render. A repository that adopts the template with `copier update` and holds a `.gitignore` keeps it, because Copier writes a file of `_skip_if_exists` only when the repository does not hold it. No workflow input or template question changes, so no consumer must follow it.

## Feasibility

- The premise holds at `origin/main`: `git ls-files templates/repository | grep -c gitignore` prints 0, and `_skip_if_exists` of `copier.yml` lists 6 files with no `.gitignore`.
- No open pull request covers #54: `devops gh pr list --search "54 in:body" --state open` lists none.
- The first test fails on the base commit: the case `defaults: files` of `tests/test-repository-template.sh` fails, because the render holds no `.gitignore`.

## Existing Tool Considered

`github/gitignore` (CC0-1.0, maintained) is the open set of ignore files. Its Python template gives `.venv/`, but it has no `.data/` entry and no Copier rendering, so the template holds a plain file with the two entries. The change adds no tool and deletes no internal code.
