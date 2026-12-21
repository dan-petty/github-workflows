# Proposal

## Why

The template updates to v0.22.8 of dan-petty/dotfiles and dan-petty/dreamscaper hold conflict markers in `.github/workflows/pre-commit.yml` and `.github/workflows/private-data.yml`, so `Workflows / Lint` fails and the pull requests cannot merge (#294). Both repositories are at v0.18.2, which has no question `pre_commit_workflow` or `private_data_workflow`. `copier update` renders the old release with the `_exclude` of the new release. There the two answers have no value, `{% if not pre_commit_workflow %}` is true, and the old render has no file to merge into.

## What Changes

- In `_exclude` of `copier.yml`, a missing `pre_commit_workflow` or `private_data_workflow` keeps its file, as the default `true` does: the condition is `is false`.
- `tests/test-repository-template.sh` renders a release with no such question and updates it to the next release with `copier update`, as Renovate does.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-pre-commit`: the exclude of `pre-commit.yml` reads a missing answer as `true`.
- `shared-workflow-private-data`: the exclude of `private-data.yml` reads a missing answer as `true`.

## Impact

`copier.yml` and the test script. A repository that answers `false` keeps its result. `pages_workflow` keeps `not pages_workflow`: its default is `false`, and a missing answer gives `false` too.

## Feasibility

Copier 9.19.1 (`copier/_main.py`, lines 1425-1428) renders the old copy with `exclude=[*self.template.exclude, *self.exclude]`, the patterns of the new release (copier-org/copier discussion 2345). `copier update --defaults --skip-answered --vcs-ref v0.22.8 --conflict rej` in a clone of dotfiles writes `pre-commit.yml.rej` and `private-data.yml.rej`, each with the hunk `@@ -0,0 +1,31 @@`. With the changed condition the same update writes no conflict.

## Existing Tool Considered

The Jinja test `false`, which is false for an undefined value. No new tool, and no internal code to delete.
