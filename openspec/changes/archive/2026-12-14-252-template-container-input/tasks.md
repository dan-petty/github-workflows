# Tasks

## 1. Add `container` input to `pr-title.yml`, `pre-commit.yml` and `private-data.yml`

Kind: behavior. Changes: `tests/test-container-input.sh`, `.github/workflows/pr-title.yml`, `.github/workflows/pre-commit.yml`, `.github/workflows/private-data.yml`.

- [x] 1.1 Extend `tests/test-container-input.sh` to check `pr-title`, `pre-commit` and `private-data` alongside `ansible` and `k8s-validate`, and confirm it fails before 1.2.
  - Verification: `$ tests/test-container-input.sh` fails on `pr-title`, `pre-commit` and `private-data` before 1.2
- [x] 1.2 Add `inputs.container` (default `true`) and the conditional `container:` expression to `.github/workflows/pr-title.yml`, `.github/workflows/pre-commit.yml` and `.github/workflows/private-data.yml`.
  - Verification: `$ tests/test-container-input.sh` prints `all checks passed` and exits 0

## 2. Pass `container` in template callers and add `private_data_workflow`

Kind: behavior. Changes: `copier.yml`, `templates/repository/{{_copier_conf.answers_file}}.jinja`, `templates/repository/.github/workflows/pr-title.yml.jinja`, `templates/repository/.github/workflows/pre-commit.yml.jinja`, `templates/repository/.github/workflows/private-data.yml.jinja`, `tests/test-repository-template.sh`.

- [x] 2.1 Update the three template callers to pass `container: ${{ vars.RUNNER == '' }}`, add `private_data_workflow` to `copier.yml` and `{{_copier_conf.answers_file}}.jinja`, and update `tests/test-repository-template.sh`.
  - Verification: `$ tests/test-repository-template.sh` exits 0

## 3. Document and lint

Kind: documents. Changes: `README.md`, `templates/README.md`.

- [x] 3.1 Document `container` on `pr-title.yml`, `pre-commit.yml` and `private-data.yml` in `README.md`, and `private_data_workflow` in `templates/README.md`.
  - Verification: `$ actionlint && git ls-files -z '*.sh' | xargs -0 -r shellcheck && zizmor --offline .github/ && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict && scripts/private-data-scan.sh dir . && openspec validate --all --strict` exits 0
