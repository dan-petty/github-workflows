# Tasks

## 1. Use the self-repository form

Kind: behavior.

- [x] 1.1 Change the expected publish job of `tests/test-repository-template.sh` to the form `$/` and add the check that the render holds no `zizmor: ignore[self-repository]`. The test fails on the template that still holds `./`.
  - Verification: `$ tests/test-repository-template.sh`
- [x] 1.2 Change each local call in `ci.yml`, `pr-title-caller.yml`, `release-caller.yml` and `release.yml.jinja` to `$/`, delete the ignore comment, and delete the rule `self-repository` of `.github/zizmor.yml`.
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`

## 2. Documents

Kind: documents.

- [x] 2.1 Change AGENTS.md rule 6 and the two paragraphs of `README.md` that state the form `./` and the actionlint 1.7.12 reason. Change the specs with the deltas of this change.
  - Verification: `$ ! git grep -n -E 'actionlint 1\.7\.12|rhysd/actionlint#711|\./\.github/workflows' -- README.md AGENTS.md .github templates`
