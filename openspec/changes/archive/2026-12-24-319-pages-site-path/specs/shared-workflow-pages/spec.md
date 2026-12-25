## ADDED Requirements

### Requirement: The repository template renders a caller of a static site
`copier.yml` SHALL declare `pages_site_path` (`str`, default `""`), which Copier asks only when `pages_workflow` is `true`. When it is empty, the rendered `.github/workflows/pages.yml` SHALL publish the documentation, and `.copier-answers.yml` SHALL hold no key of the answer. When it has a value, the rendered workflow SHALL pass the value as `site-path`, and start on `<value>/**` and its own file and on no documentation path.

#### Scenario: The default answer
- **WHEN** `tests/test-repository-template.sh` renders the template with `pages_workflow=true`
- **THEN** The rendered `pages.yml` has the documentation paths and no `site-path`, `.copier-answers.yml` holds no `pages_site_path`, and `actionlint` and `yamllint --strict` exit 0

#### Scenario: The folder of a static site
- **WHEN** `tests/test-repository-template.sh` renders the template with `pages_workflow=true` and `pages_site_path=site`
- **THEN** The rendered `pages.yml` has `site-path: site` and the trigger paths `site/**` and `.github/workflows/pages.yml` only, `.copier-answers.yml` records the answer, and `actionlint` and `yamllint --strict` exit 0

#### Scenario: A folder with the name of a number
- **WHEN** `tests/test-repository-template.sh` renders the template with `pages_workflow=true` and `pages_site_path=1.10`
- **THEN** The input `site-path` of the rendered `pages.yml` is the text `1.10`

### Requirement: The render refuses a value that is not a plain folder
The render SHALL fail with a message that names the answer `pages_site_path` when the value is not a relative folder. Each segment SHALL hold only letters, digits, `.`, `_` and `-`, and no segment SHALL be `.` or `..`.

#### Scenario: A value that is not a plain folder
- **WHEN** `tests/test-repository-template.sh` runs `copier copy` with an absolute path, a `..` segment, whitespace, `.`, a trailing slash, an empty segment or a glob in `pages_site_path`, and `copier recopy` with such a stored answer
- **THEN** Copier exits non-zero with a message that names `The answer pages_site_path`
