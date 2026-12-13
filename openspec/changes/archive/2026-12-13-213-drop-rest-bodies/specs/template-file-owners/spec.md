## ADDED Requirements

### Requirement: Reduced settings baseline
The template SHALL render `github/repository.yaml` with the keys `private_vulnerability_reporting`, `immutable_releases`, `code_scanning_default_setup` and `rulesets`, and with no `repository`, `vulnerability_alerts`, `actions_workflow_permissions` or `environments` key. The ruleset `main` SHALL hold one `code_quality` rule with `severity: errors`.

#### Scenario: Default render keys
- **WHEN** `tests/test-repository-template.sh` renders the template with the default answers
- **THEN** the rendered `github/repository.yaml` holds the keys `code_scanning_default_setup`, `immutable_releases`, `private_vulnerability_reporting` and `rulesets`, holds no `repository`, `vulnerability_alerts`, `actions_workflow_permissions` or `environments` key, and holds one ruleset `main` with one `code_quality` rule with `severity: errors`

#### Scenario: Release-flow render holds no environment
- **WHEN** `tests/test-repository-template.sh` renders the template with `release_flow=true`
- **THEN** the rendered `github/repository.yaml` holds no `environments` key

### Requirement: Hand-written schema removed
The repository MUST NOT hold the file `templates/github-repository.schema.json`, and `templates/repository/github/repository.yaml.jinja`, `github/repository.yaml` and `templates/README.md` SHALL NOT name it.

#### Scenario: No schema file or reference
- **WHEN** `tests/test-repository-template.sh` checks the source tree
- **THEN** the file `templates/github-repository.schema.json` does not exist, and the three files hold no text `github-repository.schema.json`

### Requirement: Copier update writes the reduced baseline
A `copier update` and a `copier recopy` of a managed repository SHALL write the reduced `github/repository.yaml`.

#### Scenario: Update of a rendered repository
- **WHEN** `tests/test-repository-template.sh` renders the template at `v1.0.0` and then runs `copier update` and `copier recopy` at `v1.1.0`
- **THEN** each `github/repository.yaml` equals the render of `v1.1.0` and holds none of the four dropped keys
