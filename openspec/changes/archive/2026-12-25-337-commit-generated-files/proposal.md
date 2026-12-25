# Proposal: #337

## Why
A Renovate pull request changes a package, and a folder of the repository holds the build of that package. Renovate does not build the folder, so the check that compares the folder with its build fails. The pull request stays open until a person or an agent pushes the build (#337). dan-petty/homelab#2256 needs a reusable workflow of this repository that builds the folder and commits it.

## What Changes
- `.github/workflows/generated-files.yml` is a new `workflow_call` workflow with the jobs Build and Commit. Build runs a make target of the caller with no secret and uploads the folder as an artifact. Commit takes the artifact and pushes one commit with the token of a GitHub App that the caller supplies.
- `tests/test-generated-files.sh` runs the scripts of the steps in a scratch repository, and `.github/workflows/ci.yml` runs the test.
- `tests/test-container-input.sh` covers the input `container` of the new workflow.
- `README.md` describes the workflow, its inputs, its secret and its trust limit.

The change fits one pull request.

## Capabilities
- `shared-workflow-generated-files` is new.

## Impact
No caller must change its file. A repository that wants the workflow pins the release that holds it.

## Feasibility
- `actions/create-github-app-token` v3.5.0 declares the inputs `client-id` and `permission-contents` (its `action.yml`), and `advisories.yml` of this repository calls it with `client-id`.
- `actions/upload-artifact` v7.0.2 leaves out hidden files by default, and it takes `include-hidden-files` and `overwrite` (its `action.yml`).
- The devtools image holds `gh`, `git` and `make` (the `Dockerfile` and the `mise.toml` of dan-petty/devtools).
- The script of the step `commit` ran against a local server of `git http-backend` that needs the header `Authorization`. With a wrong token the push got status 401. With the correct token the push moved the branch.

## Existing Tool Considered
The workflow calls `actions/checkout`, `actions/upload-artifact`, `actions/download-artifact` and `actions/create-github-app-token`. Only the check of the path and the commit step are new, about 45 lines of shell. `stefanzweifel/git-auto-commit-action` and `EndBug/add-and-commit` commit the changed files of the job that they run in, so they have no limit between the build and the token. The change deletes no code of this repository.
