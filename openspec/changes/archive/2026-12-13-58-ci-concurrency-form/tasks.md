# Tasks

## 1. Documents

Kind: documents. Reads: `README.md`, `.github/workflows/ci.yml`, `openspec/changes/58-ci-concurrency-form/specs/ci-concurrency/spec.md`. Changes: `README.md`.

- [x] 1.1 Run the check of a scenario of the delta on the base commit and see it exit 1
  - Verification: `$ ! git show origin/main:README.md | grep -F -q 'tag, scheduled or manual runs'`
- [x] 1.2 State the CI concurrency block, the reason for a group per push run and the case that needs another group in `README.md`, "Call the reusable workflows", after the `pr-title.yml` paragraph
  - Verification: `$ grep -F -q 'group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}' README.md && grep -F -q "cancel-in-progress: \${{ github.event_name == 'pull_request' }}" README.md && grep -F -q 'github.run_id' README.md && grep -F -q 'push run gets its own group' README.md && grep -F -q 'so a newer push does not cancel an older run' README.md && grep -F -q 'tag, scheduled or manual runs' README.md && grep -F -q 'group: ${{ github.workflow }}-${{ github.ref }}' README.md && grep -F -q 'cancel-in-progress: false' README.md`
  - Verification: `$ git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict`

## Criteria

- Group 1: `README.md` holds the block, the reason and the case, and the 3 scenarios of the delta pass.

## Workflow follow-up

- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
