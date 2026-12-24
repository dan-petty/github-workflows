# Tasks

## 1. The static site of a caller (behavior)

- [x] 1.1 Extend `tests/test-pages.sh` with the two inputs, the conditions of the steps, and the script of the step `static` for a finished folder, a folder that a command makes, a missing `index.html`, a command with no folder and a command that fails, and the script of the step `verify`
  - Verification: `$ tests/test-pages.sh`
- [x] 1.2 Add the inputs `site-path` and `build-command` and the step `static` to `.github/workflows/pages.yml`
  - Verification: `$ tests/test-pages.sh && actionlint && zizmor --offline .github/ && yamllint --strict .github/workflows/pages.yml`

## 2. The document (documents)

- [x] 2.1 Describe `pages.yml` and its inputs in `README.md`
  - Verification: `$ grep -c '^### .pages.yml.$' README.md` prints 1
