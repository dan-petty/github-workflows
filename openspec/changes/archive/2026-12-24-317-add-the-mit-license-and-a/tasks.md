# Tasks

## 1. License

Kind: documents. Changes: `LICENSE`, `README.md`.

- [x] 1.1 Add the MIT license and the section "License"
  - Verification: `$ grep -q '^MIT License$' LICENSE && grep -q '^## License$' README.md`

## 2. First screen of the README

Kind: documents. Reads: `.github/workflows/`. Changes: `README.md`.

- [x] 2.1 Write the opening, the table "Workflows" and the minimal call, and move the private-data section
  - Verification: `$ for f in $(git grep -l 'workflow_call:' -- .github/workflows); do grep -q "^| \[.$(basename "$f").\](#" README.md || exit 1; done`

## Workflow follow-up

- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person. The merge also accepts the MIT license.
