# Proposal

## Why

Issue #182 asks for a reusable workflow that builds, smoke tests and scans the container images of a caller. dan-petty/devops-cli builds and scans its images in jobs of its own `ci.yml`, and it calls `docker/build-push-action`, `docker/bake-action`, Trivy and `upload-sarif` directly. The owner decision of 2026-12-01 puts each workflow that uses an external action in this repository as a real reusable workflow, also when only one repository calls it. This repository has no image workflow.

## What Changes

- Add `.github/workflows/image.yml` with `on: workflow_call` and the inputs `bake-file`, `targets`, `smoke-dockerfile`, `smoke-command`, `report-only-targets`, `runs-on`, `timeout-minutes`, `build-timeout-minutes` and `scan-timeout-minutes`. One call is one job on one runner.
- Add `scripts/image-check.sh`, which holds the steps after the build: the tag of each target, the smoke build, the smoke command, the scan and the gate. The workflow checks out the script at its own commit, as `k8s-validate.yml` does.
- Add `.github/workflows/image-caller.yml`, which calls the workflow of the same commit on each pull request that changes it, with the fixture `tests/fixtures/image/`.
- Add the test `tests/test-image-check.sh` with a fake docker, and the job `image-script` in `ci.yml` and its gate.
- Add the section `image.yml` to `README.md`.
- `reusable-workflow-runner` takes `image.yml` in its list of workflows with the input `runs-on`.
- The new workflow needs no change of a caller, so the type is `feat`. The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-image`: the build, the smoke test, the scan and the upload of the images of a caller.

### Modified Capabilities

- `reusable-workflow-runner`: `image.yml` takes the input `runs-on`.

## Impact

- A caller pins the workflow at the first release that holds it. After the release, dan-petty/devops-cli#7330 calls it.
- The called job needs Docker on its runner, and the caller grants `security-events: write`.

## Feasibility

Confirmed on 2026-12-13.
- Docker Bake: the `README.md` of docker/bake-action v7.5.0 describes `source: .` as a local path, which resolves the bake files from the local folder, so a caller bake file needs no `cwd://` prefix.
- Trivy 0.77.0: `trivy image --help` lists `--download-db-only`, `--skip-db-update`, `--image-src`, `--ignorefile`, `--exit-code`, `--format sarif` and `--output`. The image `ghcr.io/aquasecurity/trivy:0.77.0` has the digest `sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36` in the registry API.
- actionlint and zizmor 1.33.1 accept `timeout-minutes` as an expression of an input on a job and on steps of a called workflow, and report no finding for `image.yml`.
- A hosted runner has Docker and `jq`. `tests/test-image-check.sh` passes with a fake docker, and the live proof is the run of `image-caller.yml` on the pull request.

## Existing Tool Considered

Docker Bake (`docker/bake-action`), Trivy and `github/codeql-action/upload-sarif` do the build, the scan and the upload. The alternatives check of the issue (2026-12-06) found no reusable image-check workflow, and it confirmed Docker Bake as the tool of the build step. The workflow adds only inputs and the steps that call these tools, and `scripts/image-check.sh` adds about 190 lines of glue (tag read, smoke arguments, parallel scan, SARIF id, gate). It adds no build or scan code.

This change deletes no internal code.
