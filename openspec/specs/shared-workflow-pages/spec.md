# shared-workflow-pages Specification

## Purpose

Provide a reusable GitHub Actions workflow (`pages.yml`) that builds, verifies, and optionally deploys a self-hosted Vue 3, Hummingbird, and OpenUI static GitHub Pages site for any repository, or publishes the finished static site of a caller.

## Requirements

### Requirement: Reusable Vue, Hummingbird, and OpenUI GitHub Pages workflow
`.github/workflows/pages.yml` SHALL be a `workflow_call` workflow with top-level `permissions: {}`. When `inputs.site-path` and `inputs.build-command` are empty, it SHALL run `devops docs site build --renderer vue` inside the pinned `ghcr.io/dan-petty/devtools` image and verify that the output has `index.html`, `.nojekyll`, `search-index.json`, `assets/ui/devops-ui.{css,iife.js}` and no `.md` file. It SHALL upload and deploy the Pages artifact only when `inputs.deploy` is `true`.

#### Scenario: The documentation site is complete
- **WHEN** `tests/test-pages.sh` runs the script of the step `verify` in a folder with each required file and no `.md` file.
- **THEN** The script exits 0.

#### Scenario: The documentation site is not complete
- **WHEN** `tests/test-pages.sh` runs the script of the step `verify` in a folder without `search-index.json`, and in a folder with a `.md` file.
- **THEN** The script exits 1 for each folder.

#### Scenario: Workflow passes structural, security, and lint validation offline
- **WHEN** `tests/test-pages.sh`, `actionlint`, `zizmor --offline .github/`, and `yamllint --strict` run against `.github/workflows/pages.yml`.
- **THEN** Every validator exits 0 with all actions pinned to 40-character commit SHAs, all inputs passed via `env:`, and `deploy` gated on `inputs.deploy`.

### Requirement: Optional Pages workflow in repository template and self-caller
`copier.yml` SHALL provide `pages_workflow` (`bool`, default `false`) that renders `.github/workflows/pages.yml` pinned to the template commit when `true` and omits it when `false`, and `.github/workflows/pages-caller.yml` SHALL call `$/ .github/workflows/pages.yml` to publish this repository's documentation.

#### Scenario: Rendering with pages_workflow=true produces a valid Pages caller
- **WHEN** `tests/test-repository-template.sh`, `actionlint`, `zizmor --offline .github/`, and `yamllint --strict` run.
- **THEN** The default render omits `.github/workflows/pages.yml`, the `pages_workflow=true` render emits a valid `.github/workflows/pages.yml` pinned to the template commit, and all validators exit 0.

### Requirement: A caller publishes its own static site
When `inputs.site-path` or `inputs.build-command` is not empty, `.github/workflows/pages.yml` SHALL publish the folder `inputs.site-path` of the caller in place of the documentation site. It SHALL run `inputs.build-command` in bash from the repository root before it reads the folder. The job SHALL fail when the command fails, when the folder has no `index.html`, or when `inputs.site-path` is empty.

#### Scenario: A command makes the folder
- **WHEN** `tests/test-pages.sh` runs the script of the step `static` with a command that writes `out/index.html` and the folder `out`.
- **THEN** The script exits 0 and `out/index.html` holds the text of the command.

#### Scenario: The folder is not a site
- **WHEN** `tests/test-pages.sh` runs the script of the step `static` with a folder that has no `index.html`.
- **THEN** The script exits 1 and the log holds the error `No index.html`.

#### Scenario: A command with no folder
- **WHEN** `tests/test-pages.sh` runs the script of the step `static` with a command and an empty folder input.
- **THEN** The script exits 1 before it runs the command, and the log holds the error `No site folder`.

#### Scenario: The command fails
- **WHEN** `tests/test-pages.sh` runs the script of the step `static` with the command `exit 3`.
- **THEN** The script exits 3.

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
