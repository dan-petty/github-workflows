# template-file-owners Delta Specification

## ADDED Requirements

### Requirement: The template holds no setting of a repository
The template SHALL render no file of the settings of the repository on GitHub, and `copier.yml` SHALL ask no question for such a setting, because an OpenTofu root of dan-petty/homelab and `devops repos onboard` hold them.

#### Scenario: The files and the answers of the default render
- **WHEN** `tests/test-repository-template.sh` renders the template with the default answers
- **THEN** the exact file list of the render holds no file of the folder `github/`, and `.copier-answers.yml` holds the keys `_commit`, `_src_path`, `code_owner`, `extra_labels`, `release_flow`, `scope_descriptions` and `scopes`, and no other key

### Requirement: A refused answer stops copy, update and recopy
The render SHALL refuse a value of `scopes`, `code_owner`, `scope_descriptions` or `extra_labels` that the template cannot render, and the message SHALL name the answer. The refusal SHALL stop `copier copy`, `copier update` and `copier recopy` with a nonzero exit, also for a value of the stored answers.

#### Scenario: A stored refused code_owner stops recopy
- **WHEN** `bash tests/test-repository-template.sh` renders the template with the default code owner, writes the value `dan-petty` into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits nonzero with the message `The answer code_owner`, and the rendered code owner file still holds `* @dan-petty`

#### Scenario: A stored refused scopes stops recopy
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `scopes=api`, writes the value `Bad Scope` into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits nonzero with the message `The answer scopes`, and the rendered labels still hold `scope/api`

#### Scenario: A stored refused scope_descriptions stops recopy
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `scopes=api`, writes a list in place of the mapping of `scope_descriptions` into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits nonzero with the message `The answer scope_descriptions`, and the rendered labels keep the descriptions of the accepted answers

#### Scenario: A stored refused extra_labels stops recopy
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `scopes=api`, writes the extra label `scope/docs` into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits nonzero with the message `The answer extra_labels`, and the rendered labels keep the labels of the accepted answers

#### Scenario: A stored refused scopes stops update
- **WHEN** `bash tests/test-repository-template.sh` renders the template at the tag `v1.0.0` with `scopes=api`, writes the value `Bad Scope` into the stored answers, and runs `copier update --skip-answered --defaults` at the tag `v1.1.0`
- **THEN** the command exits nonzero with the message `The answer scopes`, and the labels of the repository still hold `scope/api`

#### Scenario: A refused answer stops copy
- **WHEN** `bash tests/test-repository-template.sh` runs `copier copy` with one refused value of each of the four answers
- **THEN** each command exits nonzero with a message of the template that names the answer

## MODIFIED Requirements

### Requirement: An accepted answer still renders
The template SHALL render each value that it accepts of the answers `scopes`, `code_owner`, `scope_descriptions` and `extra_labels`, and `copier update` and `copier recopy` SHALL exit 0 and keep each accepted value of the stored answers.

#### Scenario: A stored accepted answer
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `code_owner=@dan-petty`, `scopes=api` and one extra label, writes the same values into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits 0, the rendered code owner file holds `* @dan-petty`, the rendered labels hold `scope/api` and the extra label, and the stored answers keep each value

## REMOVED Requirements

### Requirement: The required checks are an answer
**Reason**: An OpenTofu root of dan-petty/homelab holds the ruleset `main`, and the template renders no settings file.
**Migration**: Set `required_checks` of the repository in `tf/github/<owner>/repositories.yaml` of dan-petty/homelab. `copier update` removes the stored answer.

### Requirement: A stored answer that the render refuses stops the command
**Reason**: The requirement "A refused answer stops copy, update and recopy" replaces it, with no scenario of the answer `required_checks`.
**Migration**: None.

### Requirement: Reduced settings baseline
**Reason**: The template renders no settings file, and no tool reads one (dan-petty/devops-cli#7497).
**Migration**: `copier update` deletes `github/repository.yaml` in each repository of the template.

### Requirement: Hand-written schema removed
**Reason**: No file of the repository uses the schema since #213, so a rule for its absence guards nothing.
**Migration**: None.

### Requirement: Copier update writes the reduced baseline
**Reason**: The template renders no settings file, and no tool reads one (dan-petty/devops-cli#7497).
**Migration**: `copier update` deletes `github/repository.yaml` in each repository of the template.
