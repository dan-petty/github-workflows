# Tasks

## 1. Test the render of the labels caller

Kind: behavior. Changes: `tests/test-repository-template.sh`.

- [x] 1.1 `tests/test-repository-template.sh` fails while the template renders no `.github/workflows/labels.yml`: it lists the file, checks the triggers, the permissions and the pins of the caller, and checks the header of the labels template.
  - Verification: `$ tests/test-repository-template.sh`

## 2. Add the workflows and the template caller

Kind: workflows and templates. Changes: `.github/workflows/labels.yml`, `.github/workflows/labels-caller.yml`, `.github/zizmor.yml`, `templates/repository/.github/workflows/labels.yml.jinja`.

- [x] 2.1 `.github/workflows/labels.yml` is the reusable workflow of the spec: `permissions: {}`, one job with `contents: read` and `issues: write`, no checkout, the action at the commit of v7.0.0 with `skip-delete: true`.
  - Verification: `$ actionlint .github/workflows/labels.yml && zizmor --offline .github/`
- [x] 2.2 `.github/workflows/labels-caller.yml` calls it, and `.github/zizmor.yml` ignores `labels-caller.yml` for `self-repository`.
  - Verification: `$ actionlint && zizmor --offline .github/`
- [x] 2.3 The template renders the caller `.github/workflows/labels.yml`.
  - Verification: `$ tests/test-repository-template.sh`

## 3. Change the headers and the documents

Kind: documents. Changes: `.github/labels.yml`, `templates/repository/.github/labels.yml.jinja`, `README.md`, `templates/README.md`.

- [x] 3.1 The header of both labels files names the workflow Labels as the creator and updater of each label.
  - Verification: `$ tests/test-repository-template.sh && yamllint --strict -c .yamllint.yaml .github/labels.yml`
- [x] 3.2 `README.md` has the section `### labels.yml`, and `README.md` and `templates/README.md` name `.github/workflows/labels.yml` with the callers that the copier update owns.
  - Verification: `$ grep -n '^### .*labels\.yml' README.md && grep -n '\.github/workflows/labels\.yml' README.md templates/README.md`

## 4. Pending after the merge

- Pending an agent: the run of `labels-caller.yml` for the merge commit ends `success`, and each label of `.github/labels.yml` has its declared color and description (`devops gh api repos/dan-petty/github-workflows/labels --paginate --jq '.[] | {name,color,description}'`).

## Workflow follow-up

- dan-petty/infra#447: Renovate leaves the pin of the new caller to the copier update.
- dan-petty/devops-cli#8871: devops-cli takes the caller after the release.
