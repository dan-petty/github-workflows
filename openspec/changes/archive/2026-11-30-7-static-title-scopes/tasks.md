# Tasks

## 1. The title caller of the template passes the scopes

Kind: behavior.

- [x] 1.1 Add the cases of `tests/test-repository-template.sh` for the scopes of the title caller of each render, and of a `copier update` that adds a scope; they fail on the template of `main`
  - Verification: `$ mise exec -- tests/test-repository-template.sh`
- [x] 1.2 Render `with.scopes` and `with.runs-on` in `templates/repository/.github/workflows/pr-title.yml.jinja`, and grant the job `pull-requests: read` only
  - Verification: `$ mise exec -- tests/test-repository-template.sh`

## 2. The workflow takes the scopes

Kind: other.

- [x] 2.1 Give `pr-title.yml` the required input `scopes`, delete the checkouts, the mise install, the scopes step, `validateSingleCommit` and the permission `contents: read`, and list the scopes in `pr-title-caller.yml`
  - Verification: `$ mise exec -- actionlint`
  - Verification: `$ mise exec -- zizmor --offline .github/`
  - Verification: `mise exec -- actionlint` on a scratch caller of `./.github/workflows/pr-title.yml` with no `scopes` reports that the input is required
  - Verification: on a pull request into `main`, a title with a scope that the caller does not list fails `PR title / Semantic PR title`, and a title with a listed scope passes
- [x] 2.2 Delete `scripts/pr-title-scopes.sh`, `tests/test-pr-title-scopes.sh`, their step and filters of `ci.yml` and the actionlint ignore of `pr-title.yml`
  - Verification: `$ mise exec -- tests/test-ci-check-names.sh`
  - Verification: `git grep -n pr-title-scopes.sh -- . ':!openspec' ':!CHANGELOG.md'` finds nothing
- [x] 2.3 Set `bump-minor-pre-major` in `release-please-config.json`
  - Verification: `$ mise exec -- .venv/bin/check-jsonschema --schemafile https://raw.githubusercontent.com/googleapis/release-please/v17.11.2/schemas/config.json release-please-config.json`

## 3. Documents

Kind: other.

- [x] 3.1 Correct `README.md`, `templates/README.md`, the help of the question `scopes` in `copier.yml`, and the comments of the two labels files and of `mise.toml`
  - Verification: `$ mise exec -- .venv/bin/yamllint --strict .`
  - Verification: `$ mise exec -- scripts/private-data-scan.sh dir .`

## Workflow follow-up

- Each rendered repository gets the change with the copier update of the release that holds it. Renovate runs that update, so it has no follow-up issue.
- A caller that a person wrote, such as `.github/workflows/pr-title-caller.yml` of dan-petty/infra, adds `scopes` in the change that moves its pin. That repository owns the change.
- dan-petty/devops-cli puts its scopes into its answer `scopes` in the change that moves its title check to the workflow. That repository owns the change.
- Pending a person: the check that a consumer passes a title with the scope `deps` and fails a title with an unknown scope needs the release and the copier update of that consumer.
