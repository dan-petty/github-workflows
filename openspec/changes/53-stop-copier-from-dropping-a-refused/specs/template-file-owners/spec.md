## ADDED Requirements

### Requirement: A stored answer that the render refuses stops the command
The render SHALL refuse a value of `scopes`, `code_owner`, `scope_descriptions`, `extra_labels` or `required_checks` that the template cannot render, and the message SHALL name the answer. The refusal SHALL stop `copier copy`, `copier update` and `copier recopy` with a nonzero exit, also for a value of the stored answers.

#### Scenario: A stored refused required_checks stops recopy
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `required_checks=K8s,Lint`, writes the value `K8s,Lint,Build: x` into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits nonzero with the message `The answer required_checks`, and the rendered ruleset still requires the checks `K8s` and `Lint`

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

#### Scenario: A stored refused required_checks stops update
- **WHEN** `bash tests/test-repository-template.sh` renders the template at the tag `v1.0.0` with `required_checks=K8s,Lint`, writes the value `K8s,Lint,Build: x` into the stored answers, and runs `copier update --skip-answered --defaults` at the tag `v1.1.0`
- **THEN** the command exits nonzero with the message `The answer required_checks`, and the ruleset of the repository still requires the checks `K8s` and `Lint`

#### Scenario: A refused answer stops copy
- **WHEN** `bash tests/test-repository-template.sh` runs `copier copy` with one refused value of each of the five answers
- **THEN** each command exits nonzero with a message of the template that names the answer

### Requirement: An accepted answer still renders
The template SHALL render each value that it accepts of the answers `scopes`, `code_owner`, `scope_descriptions`, `extra_labels` and `required_checks`, and `copier update` and `copier recopy` SHALL exit 0 and keep each accepted value of the stored answers.

#### Scenario: A stored accepted answer
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `required_checks=K8s,Lint`, `code_owner=@dan-petty`, `scopes=api` and one extra label, writes the same values into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits 0, the rendered ruleset requires the checks `K8s` and `Lint`, the rendered code owner file holds `* @dan-petty`, the rendered labels hold `scope/api` and the extra label, and the stored answers keep each value

## MODIFIED Requirements

### Requirement: Copier refuses an extra label that it cannot render
The render SHALL refuse an extra label with a name of `scope/*` or `autorelease:*` in any letter case, one name twice with another letter case, a name that is not a text of 1 to 50 characters with no `"` or `\`, a key other than `color` and `description`, a color that is not a text of six hexadecimal digits, or a description that is not a text of 1 to 100 characters with no `"` or `\`, and the message SHALL name the answer `extra_labels`.

#### Scenario: Copier refuses each extra label of the test
- **WHEN** `bash tests/test-repository-template.sh` runs `copier copy` on the working tree with an extra label `scope/docs`, `Scope/API` or `autorelease: pending`, with the names `bug` and `BUG`, with a name that holds `"` or has 51 characters, with the color `#D73A4A`, `D73A4` or `123456` with no quotes, with no description or a description that holds `"`, with the key `colour`, with a text in place of the mapping of a label, or with a list in place of the mapping
- **THEN** each `copier copy` exits nonzero with the message `The answer extra_labels`, and the test reports each refusal
