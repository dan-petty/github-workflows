# Tasks

## 1. Test of the reduced baseline

Kind: behavior. Reads: `openspec/changes/213-drop-rest-bodies/specs/template-file-owners/spec.md`. Changes: `tests/test-repository-template.sh`.

- [x] 1.1 Write the failing cases: the keys of the default render, the ruleset `main` with its `code_quality` rule, the absent schema file and references, the case without `environments`, and the dropped keys after update and recopy
  - Verification: `$ bash tests/test-repository-template.sh`
- [x] 1.2 Drop the four REST bodies and the schema reference from the template, and delete the schema
  - Verification: `$ bash tests/test-repository-template.sh`

## 2. Documents and the baseline of this repository

Kind: documents. Reads: `templates/README.md`, `github/repository.yaml`. Changes: `templates/README.md`, `github/repository.yaml`.

- [x] 2.1 Drop the four keys and the schema reference from `github/repository.yaml`
  - Verification: `$ ! grep -q -E '^(repository|vulnerability_alerts|actions_workflow_permissions|environments):' github/repository.yaml && ! grep -q 'github-repository.schema.json' github/repository.yaml`
- [x] 2.2 Replace the schema text and the four rows of the settings table in `templates/README.md`
  - Verification: `$ ! grep -q 'github-repository.schema.json' templates/README.md`
  - Verification: `$ git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict`

## Criteria

- Group 1: `tests/test-repository-template.sh` exits 0.
- Group 2: the 3 scenarios of the delta pass.
