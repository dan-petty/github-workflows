# Tasks

## 1. Give the steps of the template files to agents

Kind: other. Changes: `templates/repository/openspec/config.yaml`, `templates/repository/.github/labels.yml.jinja`, `copier.yml`, `templates/README.md`.

- [x] 1.1 Change the rule of the `Pending a person:` bullet, the rule of a repeatable check and the comment on the first line of the context in `templates/repository/openspec/config.yaml`
  - Verification: `$ ! git grep -n -E 'A check only a person can run|a person writes|repeatable manual check' -- templates/repository/openspec/config.yaml`
- [x] 1.2 Change the example label of `extra_labels` in `copier.yml`, `templates/repository/.github/labels.yml.jinja` and `templates/README.md` to "A change that waits for a review"
  - Verification: `$ ! git grep -n 'person must review' -- copier.yml templates`
- [x] 1.3 Change the row of `openspec/config.yaml` and the paragraph on the copies of this repository in `templates/README.md`
  - Verification: `$ ! git grep -n -E 'a person writes|person keeps its own copies' -- templates/README.md`
- [x] 1.4 Run the template test
  - Verification: `$ bash tests/test-repository-template.sh`

## 2. Give the steps of the files of this repository to agents

Kind: other. Changes: `openspec/config.yaml`, `.github/labels.yml`, `github/repository.yaml`, `.github/workflows/pr-title-caller.yml`, `.github/workflows/release.yml`.

- [x] 2.1 Copy the rules of the template OpenSpec config into `openspec/config.yaml`
  - Verification: `$ diff <(sed -n '/^rules:/,$p' openspec/config.yaml) <(sed -n '/^rules:/,$p' templates/repository/openspec/config.yaml)`
- [x] 2.2 Change the comments of `.github/labels.yml`, `github/repository.yaml` and `.github/workflows/pr-title-caller.yml`, and the error of a missing release credential in `.github/workflows/release.yml`
  - Verification: `$ ! git grep -n -E 'a person keeps|A person who adds|repository admin adds' -- .github github`
- [x] 2.3 Run the lint of the workflows and the YAML files
  - Verification: `$ actionlint && zizmor --offline .github/ && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict`

## 3. Name the OpenTofu root in the scenario of the ruleset

Kind: other. Changes: `openspec/changes/140-agent-project-steps/specs/ci-check-names/spec.md`.

- [x] 3.1 Write the MODIFIED requirement `The settings baseline requires the gate and the title check` with the root `tf/github/dan-petty` of dan-petty/infra in its scenario
  - Verification: `$ git grep -q 'tf/github/dan-petty' -- openspec/specs/ci-check-names/spec.md && openspec validate --specs --strict`
