# Tasks

## 1. The template without the settings file

Kind: behavior. Changes: `tests/test-repository-template.sh`, `copier.yml`, `templates/repository/github/repository.yaml.jinja`, `github/repository.yaml`.

- [x] 1.1 Write the failing cases: the file list with no settings file, and the exact keys of `.copier-answers.yml`
  - Verification: `$ bash tests/test-repository-template.sh`
- [x] 1.2 Delete the two files and the questions `required_checks` and `code_coverage`, with the cases that read them
  - Verification: `$ bash tests/test-repository-template.sh`
  - Verification: `$ test -z "$(git ls-files github templates/repository/github templates/github-repository.schema.json)"`

## 2. The documents and the comments

Kind: documents. Changes: `README.md`, `templates/README.md`, `.github/workflows/ci.yml`, `.github/workflows/pr-title.yml`, `.github/workflows/pr-title-caller.yml`.

- [x] 2.1 Remove each name of a deleted file or question, and name the OpenTofu root of the ruleset `main`
  - Verification: `$ ! git grep -n -e required_checks -e code_coverage -e github-repository.schema.json -e github/repository.yaml -e 'ettings baseline' -- ':!openspec/changes' ':!CHANGELOG.md'`
- [x] 2.2 Run the lint of the workflows, the scripts and the YAML files
  - Verification: `$ actionlint && zizmor --offline .github/ && shellcheck tests/test-repository-template.sh && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict`

## 3. The consumers

Kind: a check that an agent runs. Changes: none.

- [x] 3.1 Run `copier update --skip-answered --defaults` on a copy of each repository of the template, to the last release and to this change. The two results differ only in the callers, the answers file and the deleted settings file
- [x] 3.2 Run `devops repos onboard <repository> --plan --template-ref <tag>` of devops-cli 0.430.0 for both renders. No row differs in its state

## Workflow follow-up

- Pending a person: the merge of the pull request, because it is outside homelab. It waits until the cluster runs devops-cli 0.430.0 or later.
