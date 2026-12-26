# template-workflow-pins Specification

## Purpose

The form of each caller of a reusable workflow of this repository that the repository template renders: a supply-chain check accepts it, and only the copier update of the template writes it.

## Requirements

### Requirement: The template pins each caller to the commit of the rendered tag
Each caller of a reusable workflow of this repository that the repository template renders SHALL be `uses: dan-petty/github-workflows/.github/workflows/<workflow>.yml@<sha> # <tag>`. `<tag>` is the tag that Copier renders (`template_ref`, else `_commit`), and `<sha>` is the commit that Copier renders (`_copier_conf.vcs_ref_hash`). No rendered caller SHALL hold a bare tag, and no rendered file SHALL call a workflow of `dan-petty/infra`.

#### Scenario: Each answer set renders a commit SHA and the tag
- **WHEN** Copier renders the working tree with each answer set of the template test
- **THEN** `tests/test-repository-template.sh` finds a 40-character commit SHA and the comment `# <tag>` in each caller of `dan-petty/github-workflows`, no bare tag, and no file that names `dan-petty/infra/.github/workflows`

#### Scenario: A render of a lightweight release tag
- **WHEN** Copier renders the template at a lightweight tag `v1.0.0` with the release flow on
- **THEN** `tests/test-repository-template.sh` finds `@<sha> # v1.0.0` in `labels.yml`, `pr-title.yml` and `release.yml`, where `<sha>` is `git rev-parse v1.0.0^{commit}`

#### Scenario: A template folder with no git
- **WHEN** Copier renders a copy of `copier.yml` and `templates/` that is not a git repository
- **THEN** `tests/test-repository-template.sh` finds that the render fails with the message "Copier gives no commit of the template"

#### Scenario: This repository holds each called workflow
- **WHEN** Copier renders the working tree with the release flow on
- **THEN** `tests/test-repository-template.sh` finds each called workflow of this repository in `.github/workflows/` with `on: workflow_call`, and each secret that the release caller passes

#### Scenario: A supply-chain check of the render
- **WHEN** `zizmor --offline` checks the workflows of a render of a release tag
- **THEN** it reports no `unpinned-uses` finding

### Requirement: A long tag keeps each caller lint-clean
The repository template SHALL render each caller of a workflow of this repository so that `yamllint --strict` accepts it with a tag of 12 characters.

#### Scenario: A render with a long tag
- **WHEN** Copier renders the working tree with `template_ref=v100.100.100`, the release flow and the Pages workflow
- **THEN** `tests/test-repository-template.sh` runs `yamllint --strict` on each rendered YAML file, and it passes

### Requirement: Renovate leaves each rendered caller to the copier update
One package rule of `renovate/base.json` SHALL turn off the github-actions manager for the package `dan-petty/github-workflows` in each workflow file of `templates/repository/` that calls a workflow of this repository, and SHALL name no other file.

#### Scenario: The rule names the callers of the template
- **WHEN** `tests/test-renovate-presets.sh` compares `matchFileNames` of the rule with the workflow files of `templates/repository/` that hold `uses: dan-petty/github-workflows/`
- **THEN** the two lists are equal, and the list holds `.github/workflows/pages.yml`
