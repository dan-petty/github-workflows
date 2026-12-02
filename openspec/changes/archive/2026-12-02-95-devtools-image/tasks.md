# Tasks

## 1. The workflows run in the image

Kind: other.

- [x] 1.1 Give each job of `lint.yml`, `private-data.yml`, `k8s-validate.yml`, `opentofu.yml` and `ansible.yml` the image, delete the mise, `uv` and `npm` steps and variables, and the checkouts that only fed them, and delete the inputs `setup-target` and `tools`
  - Verification: `$ actionlint` and `$ zizmor --offline .github/` exit 0 in the image
- [x] 1.2 Run the Renovate check of `lint.yml` with the action pinned to a commit
  - Verification: `$ actionlint` and `$ zizmor --offline .github/` exit 0 in the image
- [x] 1.3 Give each tool job of `ci.yml` the image, delete its install steps and the filters of the deleted files
  - Verification: `$ actionlint` exits 0 in the image

## 2. The files that only fed the installs

Kind: other.

- [x] 2.1 Delete `mise.toml`, `mise.lock`, `pyproject.toml`, `uv.lock`, `package.json`, `package-lock.json`, the fixture files of mise and uv, the Renovate rules of mise, npm and pep621, and the entries of `.gitignore`, `.yamllint.yaml` and `.gitleaks.toml` for `.venv` and `node_modules`
  - Verification: `$ git grep -n -i -E "mise|uv\.lock|package-lock" -- . ':!openspec' ':!CHANGELOG.md'` prints only the lines of README.md and AGENTS.md that say a caller needs none
- [x] 2.2 Delete the checks of the template test that need check-jsonschema and the Renovate validator, and the `check-tool` target of the fixture
  - Verification: `$ tests/test-repository-template.sh` and `$ tests/test-run-checks.sh` exit 0 in the image

## 3. Tests and documents

Kind: other.

- [x] 3.1 Run the remaining shell tests and the scripts on the fixtures in the image
  - Verification: `$ tests/test-k8s-validate.sh`, `$ tests/test-opentofu-check.sh`, `$ tests/test-private-data-scan.sh`, `$ tests/test-changes-steps.sh` and `$ tests/test-kube-linter-config.sh` exit 0 in the image
- [x] 3.2 Update README.md, AGENTS.md, templates/README.md, the headers of the workflows and the specs
  - Verification: `$ yamllint --strict .` and `$ scripts/private-data-scan.sh dir .` exit 0 in the image, and `$ devops openspec check` exits 0

## Workflow follow-up

- Live check after the push: each check of `ci.yml` passes in the image, and the pull of the image takes less than the limit of 5 minutes for a check.
- Pending a person: each caller of `ansible.yml`, `k8s-validate.yml` and `opentofu.yml` removes the inputs `setup-target` and `tools`, and its `mise.toml`, `mise.lock` and tool pins of `uv.lock`, after the release.
- The check of the schema of `github/repository.yaml` and of the release-please files leaves the template test. A later item can add it back with a tool that the owner allows.
