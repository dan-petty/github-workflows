# Proposal: Add optional pages.yml workflow to repository template and self-caller

## Why
Copier-managed repositories need a single template toggle (`pages_workflow`) to render `.github/workflows/pages.yml` pinned to the template release tag, and `dan-petty/github-workflows` itself should publish its own docs using `$/ .github/workflows/pages.yml` (#266).

## What Changes
- Add `pages_workflow` (`bool`, default `false`) to `copier.yml`, exclude `.github/workflows/pages.yml` when `false`, and omit the default answer from `.copier-answers.yml`.
- Add `templates/repository/.github/workflows/pages.yml.jinja` calling `dan-petty/github-workflows/.github/workflows/pages.yml` pinned at `_copier_conf.vcs_ref_hash`.
- Add `.github/workflows/pages-caller.yml` calling `$/ .github/workflows/pages.yml` on `push` to `main` and `workflow_dispatch`.
- Add template test coverage in `tests/test-repository-template.sh`.

This change fits one pull request.

## Feasibility
Confirmed against `copier.yml`, `templates/repository/.github/workflows/private-data.yml.jinja`, `.github/workflows/pages.yml`, and `tests/test-repository-template.sh`.

## Existing Tool Considered
Uses Copier's built-in `_exclude` and `.jinja` templating plus `.github/workflows/pages.yml`. No internal code is deleted.
