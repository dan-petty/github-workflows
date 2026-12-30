# Proposal: A reusable workflow that creates an issue from a file

## Why

Work comes back each week or each month, such as an evaluation or a research task (#365). No workflow of this repository creates an issue, so each caller must write its own step. The owner decided on 2026-12-01 that a published action lives in a reusable workflow of this repository.

## What Changes

- Add `.github/workflows/issue-from-file.yml` with the inputs `title`, `content-filepath`, `labels` and `runs-on`, and the output `issue-number`.
- Add the workflow to `README.md`.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-issue-from-file`: the reusable workflow `issue-from-file.yml`.

### Modified Capabilities

None.

## Impact

- Files: `.github/workflows/issue-from-file.yml`, `README.md`.
- No caller of this repository: each run creates an issue. dan-petty/devops-cli#12131 is the first caller.

## Feasibility

- The tag `v6.1.1` of `peter-evans/create-issue-from-file` is the commit `5e825b443e5030d175b69ded68a4ad8c08df6a8d`, read from the GitHub API on 2026-12-30.
- `action.yml` of that tag has the inputs `title`, `content-filepath` and `labels`, the output `issue-number`, and the token `${{ github.token }}` as default.
- `src/main.ts` of that tag logs "File not found" and ends with success when the file is missing. So a step before the action checks the file.

## Existing Tool Considered

`peter-evans/create-issue-from-file` (MIT, release v6.1.1 of 2026-12-29), which this change adopts. Rejected: `JasonEtco/create-an-issue`, whose last release is of 2024-02-15, and a step with the GitHub CLI in each caller. The change deletes no internal code.
