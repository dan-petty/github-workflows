# Proposal: A reusable labels workflow

## Why

Issue #165. A label of `.github/labels.yml` gets its declared color and description on GitHub only when `devops repos onboard` creates it. Row 8 of that command keeps a label that differs. A roadmap job can add a `scope/*` label to an issue before row 8 runs. GitHub then creates the label with the color `ededed` and no description, and a later change of the file never reaches GitHub. The owner decided on 2026-12-01 and 2026-12-02 that a published action for a standard task lives in a reusable workflow of this repository.

## What Changes

- Add `.github/workflows/labels.yml` with `on: workflow_call` and the input `runs-on`. Its one job runs `crazy-max/ghaction-github-labeler` at the commit of v7.0.0 with `skip-delete: true` and `files: .github/labels.yml`. The job runs no checkout step, because the action reads the file through the GitHub API at the workflow SHA.
- Add the caller `templates/repository/.github/workflows/labels.yml.jinja`. It runs on a push to `main` that changes `.github/labels.yml` or `.github/workflows/labels.yml`, and on `workflow_dispatch`. It pins the release commit of this repository, as the rendered `pr-title.yml` does.
- Add the caller `.github/workflows/labels-caller.yml` of this repository, and add it to the `self-repository` ignore list of `.github/zizmor.yml`.
- Change the header of `.github/labels.yml` and of `templates/repository/.github/labels.yml.jinja`: the workflow Labels creates and updates each label of the file.
- Change `tests/test-repository-template.sh`, `README.md` and `templates/README.md`.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-labels`: the reusable workflow `labels.yml`.

### Modified Capabilities

- `template-workflow-pins`: the template renders the caller `labels.yml`, and the copier update owns its pin.

## Impact

- Code: `.github/workflows/labels.yml`, `.github/workflows/labels-caller.yml`, `.github/zizmor.yml`, `.github/labels.yml`, `templates/repository/.github/workflows/labels.yml.jinja`, `templates/repository/.github/labels.yml.jinja`, `tests/test-repository-template.sh`, `README.md`, `templates/README.md`. A repository that renders the template gets the caller at its next copier update.

## Feasibility

- `git ls-remote https://github.com/crazy-max/ghaction-github-labeler refs/tags/v7.0.0` gives the commit `092cfbf23c7572d3b5d55be3d667ede3df412e52`.
- `action.yml` of that commit holds the inputs `files`, `skip-delete` and `github-token` (default `${{ github.token }}`). It runs on `node24`.
- The README of that commit says: "The action reads the label configuration from the workflow repository at the workflow SHA through the GitHub API. [...] No checkout is required." So the job runs no checkout step. This differs from step 1 of the issue body, and the refine block of the issue states the same.
- `renovate/base.json` already lists `.github/workflows/labels.yml` in the package rule that leaves the pin to the copier update.

## Existing Tool Considered

`crazy-max/ghaction-github-labeler` (MIT, release v7.0.0, maintained) creates each missing label and updates each color or description that differs. With `skip-delete: true` it deletes no label, so the workflow labels of devops-cli stay. The change adopts it and builds no sync code. Rejected: a PATCH in row 8 of `devops repos onboard` (more custom code, and row 8 runs only every 241 minutes), OpenTofu `github_issue_labels` (deletes each label that it does not list), and a workflow that runs `devops gh label sync` (the devtools image does not hold devops-cli, and no install step is allowed). The change deletes no internal code.
