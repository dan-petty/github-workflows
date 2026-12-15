## ADDED Requirements

### Requirement: Optional Pages workflow in repository template and self-caller
`copier.yml` SHALL provide `pages_workflow` (`bool`, default `false`) that renders `.github/workflows/pages.yml` pinned to the template commit when `true` and omits it when `false`, and `.github/workflows/pages-caller.yml` SHALL call `$/ .github/workflows/pages.yml` to publish this repository's documentation.

#### Scenario: Rendering with pages_workflow=true produces a valid Pages caller
- **WHEN** `tests/test-repository-template.sh`, `actionlint`, `zizmor --offline .github/`, and `yamllint --strict` run.
- **THEN** The default render omits `.github/workflows/pages.yml`, the `pages_workflow=true` render emits a valid `.github/workflows/pages.yml` pinned to the template commit, and all validators exit 0.
