# Proposal: #317

## Why

The purpose of this repository is reuse, but it has no license, so by default nobody else can reuse it (#317). The first screen of the README lists 15 workflow names in one table cell with no purpose, and shows no call.

## What Changes

- The new file `LICENSE` holds the MIT text of dan-petty/infra. The README gets a section "License".
- The first paragraph of `README.md` says what the repository holds and for whom.
- The new section "Workflows" lists each reusable workflow with its purpose and a link to its section, and shows a minimal call.
- The section "The repository holds no private data" moves below the workflow sections, with the same heading and text.
- The table "Layout" refers to the section "Workflows" and names the caller `pages-caller.yml`.

The change is documents only, so it has no spec delta. It fits one pull request.

## Capabilities

None.

## Impact

`README.md` and `LICENSE`. The merge puts the repository under the MIT license. No workflow input, template question or heading changes, so no consumer must follow the change.

## Feasibility

- No file of `origin/main` has the name `LICENSE`, and dan-petty/infra has an MIT `LICENSE`.
- dan-petty/infra links to `#pin-a-release` and `#call-the-reusable-workflows`. Both headings stay.
- `lint.yml` needs `contents: read` only, as its section says.

## Existing Tool Considered

The change is prose and a standard license text. It adds no tool and deletes no code.
