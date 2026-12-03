# Tasks

## 1. Give the template and its copy one person gate and one retry limit

Kind: other. Changes: `templates/repository/openspec/config.yaml`, `openspec/config.yaml`, `templates/README.md`.

- [x] 1.1 Write the list of 7 steps, the limit of 1 retry and the separate session in the template config and in `templates/README.md`
  - Verification: `$ ! git grep -n -E 'failed retries|at most 2' -- templates openspec/config.yaml`
- [x] 1.2 Copy the rules of the template config into `openspec/config.yaml`
  - Verification: `$ diff <(sed -n '/^rules:/,$p' openspec/config.yaml) <(sed -n '/^rules:/,$p' templates/repository/openspec/config.yaml)`
- [x] 1.3 Run the template test
  - Verification: `$ bash tests/test-repository-template.sh`

## 2. Give the instructions and the comments of this repository the same wording

Kind: other. Changes: `AGENTS.md`, `.github/labels.yml`, `github/repository.yaml`, `.github/workflows/pr-title-caller.yml`, `.github/workflows/release.yml`.

- [x] 2.1 Change rule 11 of `AGENTS.md` and the comments of the 3 files
  - Verification: `$ ! git grep -n -E 'failed retries|at most 2 times|Only a person merges' -- AGENTS.md .github github`
- [x] 2.2 Change the message of a missing release credential
  - Verification: `$ git grep -q 'a person starts the release' -- .github/workflows/release.yml`
- [x] 2.3 Run the lint of the workflows and the YAML files
  - Verification: `$ actionlint && zizmor --offline .github/ && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict`
