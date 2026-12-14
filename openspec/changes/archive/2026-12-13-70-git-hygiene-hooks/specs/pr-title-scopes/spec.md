## REMOVED Requirements

### Requirement: A caller gives the scopes of the title check
**Reason**: The title check runs `cz check`, which accepts any scope, so the workflow takes no list of scopes.
**Migration**: The requirement "The pull request title check uses commitizen" of the capability `pr-title-commitizen` replaces it. A caller drops the input `scopes`.

### Requirement: The template caller passes the scopes of the answers
**Reason**: The title check takes no scope list, so the caller passes none.
**Migration**: The answer `scopes` still gives the labels `scope/*`.

## MODIFIED Requirements

### Requirement: The header of the labels template names the source of the scopes

The header comment of `.github/labels.yml`, which `templates/repository/.github/labels.yml.jinja` renders, SHALL state that the Copier answer `scopes` gives the labels `scope/*`, and that the title check reads no labels file and takes no list of scopes. It SHALL hold no sentence that the check accepts the scope of a label of that file.

#### Scenario: The header of the template names the answer scopes

- **WHEN** `bash tests/test-repository-template.sh` runs in the devtools image
- **THEN** each case whose name starts `labels template header:` passes: the header of `templates/repository/.github/labels.yml.jinja` names the answer `scopes`, holds the text `scope/*` and the text `no labels file`, and holds no text `PR title check accepts the scope of`

#### Scenario: The header keeps the labels of the render

- **WHEN** Copier renders the working tree with each answer set of the template test
- **THEN** `tests/test-repository-template.sh` finds the same labels `scope/*`, their descriptions, the two `autorelease:` labels of the release flow and each label of the answer `extra_labels` in `.github/labels.yml`, and `yamllint --strict` accepts the file
