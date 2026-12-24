# Tasks

## 1. The question and the caller (behavior)

- [x] 1.1 Extend `tests/test-repository-template.sh` with a render of the documentation caller, of `pages_site_path=site` and of a folder with the name of a number, their validators, trigger paths, inputs and answers files, and each refused value at `copier copy` and `copier recopy`
  - Verification: `$ tests/test-repository-template.sh`
- [x] 1.2 Add the question `pages_site_path` to `copier.yml`, the check and the conditions to `templates/repository/.github/workflows/pages.yml.jinja`, and the default to the answers file
  - Verification: `$ tests/test-repository-template.sh`

## 2. The documents (documents)

- [x] 2.1 Describe `pages_workflow`, `pages_site_path` and the rendered `pages.yml` in `templates/README.md`, and name the question in the section `pages.yml` of `README.md`
  - Verification: `$ grep -c pages_site_path README.md` prints 1 and `$ grep -c '^| .pages_site_path' templates/README.md` prints 1
