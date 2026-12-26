# template-workflow-pins Delta Specification

## ADDED Requirements

### Requirement: Renovate leaves each rendered caller to the copier update
One package rule of `renovate/base.json` SHALL turn off the github-actions manager for the package `dan-petty/github-workflows` in each workflow file of `templates/repository/` that calls a workflow of this repository, and SHALL name no other file.

#### Scenario: The rule names the callers of the template
- **WHEN** `tests/test-renovate-presets.sh` compares `matchFileNames` of the rule with the workflow files of `templates/repository/` that hold `uses: dan-petty/github-workflows/`
- **THEN** the two lists are equal, and the list holds `.github/workflows/pages.yml`
