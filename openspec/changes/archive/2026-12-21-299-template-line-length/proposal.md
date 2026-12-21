# Proposal: #299

## Why

The template renders some `uses:` lines of its callers with no yamllint disable comment (#299). A commit SHA of 40 characters and a long tag take such a line over 120 characters. With the tag `v0.22.10`, the line of `advisories.yml` has 121 characters, so `yamllint --strict` fails on the template update of a consumer.

## What Changes

The templates of `labels.yml`, `pr-title.yml` and `release.yml` get the comment `# yamllint disable-line rule:line-length` above each `uses:` line, as `pages.yml`, `pre-commit.yml` and `private-data.yml` have it.

## Capabilities

Modifies `template-workflow-pins`.

## Impact

The next template update of each consumer adds the comment lines. No job, input or check changes. The change fits one pull request.

## Feasibility

The job `Workflows / Lint` of dan-petty/infra#605 fails with `43:121 [line-length] line too long (121 > 120 characters)` in `.github/workflows/release.yml`. A render with `template_ref=v100.100.100` fails `yamllint --strict` in `labels.yml`, `pr-title.yml` and `release.yml`.

## Existing Tool Considered

yamllint 1.x has the comment `yamllint disable-line` for one line. No code is built and none is deleted.
