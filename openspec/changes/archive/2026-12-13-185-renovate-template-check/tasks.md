# Tasks

## 1. Workflows

Kind: workflows. Reads: `.github/workflows/ci.yml`, `.github/workflows/lint.yml`. Changes: `.github/workflows/ci.yml`.

- [x] 1.1 Run the check on the base commit and see it exit 1
  - Verification: `$ ! git show origin/main:.github/workflows/ci.yml | yq '.jobs.workflows.with."renovate-config-files"' | grep -q -x 'templates/repository/.github/renovate.json'`
- [x] 1.2 Add `templates/repository/.github/renovate.json` to the input `renovate-config-files` of the job `workflows`, and name it in the comment of the job
  - Verification: `$ yq '.jobs.workflows.with."renovate-config-files"' .github/workflows/ci.yml | grep -q -x 'templates/repository/.github/renovate.json'`
  - Verification: `$ actionlint .github/workflows/ci.yml`
  - Verification: `$ yamllint --strict .github/workflows/ci.yml`

## Criteria

- Group 1: the input lists the template file, and `actionlint` and `yamllint --strict` pass.

## Workflow follow-up

- The release-please check of #185 (check-jsonschema on the rendered files) is work of #187 and waits for the devtools image.
- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
