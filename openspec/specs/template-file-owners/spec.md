# template-file-owners Specification

## Purpose

The owner of each file of the repository template of this repository, so that `copier update` and `copier recopy` give no conflict and keep the content of the repository, and the scope descriptions and the extra labels that a repository holds as answers.

## Requirements

### Requirement: Each file of the template has one owner
The template SHALL own each file that it renders, except these files of `_skip_if_exists`, which the repository owns after the first copy: `.github/renovate.json`, `.gitignore`, `.pre-commit-config.yaml`, `.devops/project.toml`, `version.txt`, `.release-please-manifest.json` and `release-please-config.json`. `copier update` and `copier recopy --overwrite` SHALL render each file of the template at the target tag, keep each file of the repository, and write no conflict.

#### Scenario: A copier update of a repository with its own content
- **WHEN** a render of `v1.0.0` holds its own content in the seven files of the repository, such as `draft` and `force-tag-creation` in `release-please-config.json`, the tag `v1.1.0` changes each file of the template, and `copier update --skip-answered --defaults --vcs-ref v1.1.0` runs
- **THEN** `tests/test-repository-template.sh` finds no conflict, no change in the seven files, each other file equal to a render of `v1.1.0`, and each caller pinned to the commit of `v1.1.0`

#### Scenario: The re-adoption of a repository with changed template files
- **WHEN** the same repository also holds a label, a comment and caller pins of another release that the template does not render, and `copier recopy --skip-answered --defaults --overwrite --vcs-ref v1.1.0` runs
- **THEN** `tests/test-repository-template.sh` finds no conflict, no change in the seven files, and each other file equal to a render of `v1.1.0`

### Requirement: The scope descriptions are an answer
The template SHALL render the description of a `scope/<scope>` label from the answer `scope_descriptions`, a mapping of a scope to its description, and else the description of the template. Copier SHALL refuse a description of a scope that is not `ci`, `deps`, `docs` or a scope of `scopes`, and a description that is not a text of 1 to 100 characters with no `"` or `\`.

#### Scenario: The answer gives a scope label its description
- **WHEN** Copier renders the working tree with `scopes=api,worker` and `scope_descriptions={api: "The HTTP API in api/", ci: "Workflows: build, scan and publish"}`
- **THEN** `tests/test-repository-template.sh` finds these two descriptions, the descriptions of the template for `deps` and `docs`, and "The area worker of this repository"

#### Scenario: Copier refuses a description that it cannot render
- **WHEN** Copier renders the working tree with a description of the scope `api` and no scope `api`, with a description that holds `"`, with an empty description, or with a list in place of a mapping
- **THEN** `copier copy` fails each time, and `tests/test-repository-template.sh` reports each refusal

### Requirement: The template renders the folders of OpenSpec
The template SHALL render an empty `openspec/specs/.gitkeep` and an empty `openspec/changes/archive/.gitkeep` next to `openspec/config.yaml`, the layout that `openspec init` writes, so that a repository holds `openspec/specs/` before its first archived spec.

#### Scenario: Each render holds the two empty files
- **WHEN** Copier renders the working tree with each answer set of the test
- **THEN** `tests/test-repository-template.sh` finds `openspec/specs/.gitkeep` and `openspec/changes/archive/.gitkeep` in the exact file list of each render, each with 0 bytes

### Requirement: The extra labels are an answer
The template SHALL write each label of the answer `extra_labels`, a mapping of a label name to its `color` and `description`, into `.github/labels.yml` after the labels of the template, in the order of the answer. The default answer `{}` SHALL add no label.

#### Scenario: The answer adds the labels of the repository
- **WHEN** Copier renders the working tree with `release_flow=true`, `scopes=api` and `extra_labels` of the two labels `certified-by-sentinel` and `needs-guardrail`
- **THEN** `tests/test-repository-template.sh` finds the scope labels, the two `autorelease:` labels and then the two extra labels with their colors and descriptions, finds `extra_labels` in `.copier-answers.yml`, and `yamllint --strict` accepts `.github/labels.yml`

#### Scenario: The default answer adds no label
- **WHEN** Copier renders the working tree with the default answers
- **THEN** `tests/test-repository-template.sh` finds only the labels `scope/ci`, `scope/deps` and `scope/docs`, and `extra_labels: {}` in `.copier-answers.yml`

### Requirement: Copier refuses an extra label that it cannot render
The render SHALL refuse an extra label with a name of `scope/*` or `autorelease:*` in any letter case, one name twice with another letter case, a name that is not a text of 1 to 50 characters with no `"` or `\`, a key other than `color` and `description`, a color that is not a text of six hexadecimal digits, or a description that is not a text of 1 to 100 characters with no `"` or `\`, and the message SHALL name the answer `extra_labels`.

#### Scenario: Copier refuses each extra label of the test
- **WHEN** `bash tests/test-repository-template.sh` runs `copier copy` on the working tree with an extra label `scope/docs`, `Scope/API` or `autorelease: pending`, with the names `bug` and `BUG`, with a name that holds `"` or has 51 characters, with the color `#D73A4A`, `D73A4` or `123456` with no quotes, with no description or a description that holds `"`, with the key `colour`, with a text in place of the mapping of a label, or with a list in place of the mapping
- **THEN** each `copier copy` exits nonzero with the message `The answer extra_labels`, and the test reports each refusal

### Requirement: An accepted answer still renders
The template SHALL render each value that it accepts of the answers `scopes`, `code_owner`, `scope_descriptions` and `extra_labels`, and `copier update` and `copier recopy` SHALL exit 0 and keep each accepted value of the stored answers.

#### Scenario: A stored accepted answer
- **WHEN** `bash tests/test-repository-template.sh` renders the template with `code_owner=@dan-petty`, `scopes=api` and one extra label, writes the same values into the stored answers, and runs `copier recopy --skip-answered --defaults --overwrite`
- **THEN** the command exits 0, the rendered code owner file holds `* @dan-petty`, the rendered labels hold `scope/api` and the extra label, and the stored answers keep each value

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
