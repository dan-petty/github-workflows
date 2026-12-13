# Tasks

## 1. Template pre-commit baseline

Kind: behavior. Reads: `templates/repository/.pre-commit-config.yaml`, `.pre-commit-hooks.yaml`, `copier.yml`. Changes: `tests/test-repository-template.sh`, `templates/repository/.pre-commit-config.yaml.jinja`.

- [x] 1.1 Write the failing cases: the added hooks run, one install writes the three hook types, `commitizen` refuses a message with no type and one of 73 characters and accepts `feat(api)!: add the endpoint`, `commitizen-branch` refuses a bad commit at push, the render holds no commitizen configuration file and `release.yml` names no commitizen
  - Verification: `$ tests/test-repository-template.sh`
- [x] 1.2 Render the config from `.pre-commit-config.yaml.jinja` with the new hooks, `minimum_pre_commit_version` and `default_install_hook_types`
  - Verification: `$ tests/test-repository-template.sh`

## 2. Title check with commitizen

Kind: behavior. Reads: `.github/workflows/pr-title.yml`, `.github/workflows/pr-title-caller.yml`. Changes: `tests/test-repository-template.sh`, `.github/workflows/pr-title.yml`, `.github/workflows/pr-title-caller.yml`, `templates/repository/.github/workflows/pr-title.yml.jinja`.

- [x] 2.1 Write the failing cases: the step of `pr-title.yml` accepts `feat(api)!: add the endpoint` and refuses `bad title` and a title of 73 characters, the workflow declares no input `scopes`, and the callers pass none
  - Verification: `$ tests/test-repository-template.sh`
- [x] 2.2 Run `cz check` in the devtools image in `pr-title.yml`, drop `scopes` and `subjectPattern`, and update both callers
  - Verification: `$ tests/test-repository-template.sh`
  - Verification: `$ actionlint .github/workflows/pr-title.yml .github/workflows/pr-title-caller.yml`
  - Verification: `$ zizmor --offline .github/`

## 3. Texts of the scope list

Kind: documents. Changes: `.github/labels.yml`, `templates/repository/.github/labels.yml.jinja`, `copier.yml`, `templates/README.md`, `README.md`, `tests/test-repository-template.sh`, `openspec/specs/pr-title-scopes/spec.md`.

- [x] 3.1 Remove each text that says the title check accepts only a listed scope, and the helpers `title_scopes` and `label_scopes`
  - Verification: `$ ! grep -n -E 'subjectPattern|The scope is optional|The input is required|must be in the input scopes|the title check accepts it|A caller gives the scopes|title_scopes|label_scopes' .github/workflows/pr-title.yml .github/workflows/pr-title-caller.yml .github/labels.yml templates/repository/.github/workflows/pr-title.yml.jinja templates/repository/.github/labels.yml.jinja copier.yml templates/README.md README.md openspec/specs/pr-title-scopes/spec.md tests/test-repository-template.sh`

## 4. Pull request hook run and secret scan

Kind: behavior. Reads: `.github/workflows/private-data.yml`, `scripts/private-data-scan.sh`, `.github/workflows/lint.yml`. Changes: `tests/test-private-data-scan.sh`, `tests/test-repository-template.sh`, `.github/workflows/ci.yml`, `.github/workflows/private-data.yml`, `.github/workflows/pre-commit.yml`, `templates/repository/.github/workflows/pre-commit.yml.jinja`, `templates/repository/.github/workflows/private-data.yml.jinja`.

- [x] 4.1 Write the failing cases: a range scan finds a secret that a later commit removes, the render holds the two callers with the trigger and the concurrency block, and the title caller has no concurrency group
  - Verification: `$ tests/test-private-data-scan.sh`
  - Verification: `$ tests/test-repository-template.sh`
- [x] 4.2 Add the base..head scan to `private-data.yml`, the reusable workflow `pre-commit.yml` and the two template callers
  - Verification: `$ tests/test-private-data-scan.sh`
  - Verification: `$ tests/test-repository-template.sh`
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`

## 5. Documents

Kind: documents. Changes: `README.md`, `templates/README.md`.

- [x] 5.1 Document `pre-commit.yml`, the new hooks, the callers and the breaking change of `pr-title.yml` in `README.md` and `templates/README.md`
  - Verification: `$ yamllint --strict .github/workflows/pre-commit.yml .github/workflows/pr-title.yml .github/workflows/private-data.yml`

## Criteria

- Group 1: the render runs the new hooks, installs three hook types and refuses the bad messages.
- Group 2: the title command accepts a scoped breaking change and refuses a bad title and a long title.
- Group 3: the search of the stale scope-list texts exits 1.
- Group 4: a range scan finds a secret of an earlier commit, and the callers pass `actionlint` and `zizmor`.

## Workflow follow-up

- After the release, an agent files one `devops roadmap intake` item in each existing template repository. Each item adds the new hooks and `minimum_pre_commit_version` to its own `.pre-commit-config.yaml`, and the agent fixes the findings in the same pull request.
- The live checks of the scenarios (a pull request of a rendered template repository) run after the release, when a repository pins the new tag.
