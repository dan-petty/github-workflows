## ADDED Requirements

### Requirement: A long tag keeps each caller lint-clean
The repository template SHALL render each caller of a workflow of this repository so that `yamllint --strict` accepts it with a tag of 12 characters.

#### Scenario: A render with a long tag
- **WHEN** Copier renders the working tree with `template_ref=v100.100.100`, the release flow and the Pages workflow
- **THEN** `tests/test-repository-template.sh` runs `yamllint --strict` on each rendered YAML file, and it passes
