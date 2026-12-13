# Tasks

## 1. Render a .gitignore

Kind: behavior. Reads: `copier.yml`, `templates/README.md`, `tests/test-repository-template.sh`, `openspec/changes/54-gitignore-template/specs/template-gitignore/spec.md`. Changes: `tests/test-repository-template.sh`, `templates/repository/.gitignore`, `copier.yml`, `templates/README.md`.

- [x] 1.1 In `tests/test-repository-template.sh`, add `.gitignore` to the lists `common` and `kept`, and add the cases `defaults: .gitignore`, `defaults: .data/ is ignored`, and the write of `.env` into the `.gitignore` of the render of `v1.0.0`. See the cases `defaults: files` and `defaults: .gitignore` fail on the base commit
  - Verification: `$ ! git diff --quiet origin/main -- tests/test-repository-template.sh`
- [x] 1.2 Add `templates/repository/.gitignore` with the lines `.data/` and `.venv/`
  - Verification: `$ git grep -x -F -e '.data/' -e '.venv/' -- templates/repository/.gitignore`
- [x] 1.3 Add `.gitignore` to `_skip_if_exists` of `copier.yml`, with the new text in its header comment
  - Verification: `$ yq -e '._skip_if_exists[] | select(. == ".gitignore")' copier.yml`
- [x] 1.4 Add the row `.gitignore` to "Files" of `templates/README.md` and the file to the list in "Owners"
  - Verification: `$ git grep -F -q '| `.gitignore` |' templates/README.md`
- [x] 1.5 Run the test of the template and see each case pass
  - Verification: `$ tests/test-repository-template.sh`

## Criteria

- Group 1: the 3 requirements of `template-gitignore` and the requirement of `template-file-owners` pass in `tests/test-repository-template.sh`.
