# Design

## Decisions

- **One job for all targets of a call.** The step list of a workflow is fixed, so a step cannot come from an input, and one job keeps one build graph and one runner.
- **Put the steps after the build in `scripts/image-check.sh`.** A script is testable offline with a fake docker, and its inputs come from `env`, so zizmor finds no template injection. The workflow checks out the script at `job.workflow_sha`, moves it to `$RUNNER_TEMP` and removes the checkout, as `k8s-validate.yml` does with `run-checks.sh`. The smoke build context then holds only the files of the caller.
- **Build with `docker/bake-action` with `source: .`.** The default source is a Git context, which needs the prefix `cwd://` for a local bake file. A local source keeps the bake file path of the caller as written.
- **Use `docker/setup-buildx-action` and build the smoke stage with `--builder default`.** The builder of the action has the driver `docker-container`, which supports the cache types of a caller bake file but cannot read an image of the local image store. The builder `default` reads the image that the bake step loaded.
- **Scan with `docker run` of the Trivy image, pinned by digest, as the user of the runner.** The container gets the group of the Docker socket, so it reads the local image and writes no file that is owned by root. One `--download-db-only` run comes first, so the scans at the same time share the database.
- **The scan step never fails for a finding.** It writes the exit code of each scan to `.image-check/status/<target>`. The upload step runs when a SARIF file exists. The last step `gate` fails the job when a code is not 0 or a result is missing, so a failed gate scan still reaches code scanning.
- **Write `automationDetails.id` with `jq`.** Trivy has no option for the id. code scanning needs a unique id for each file of an uploaded folder, and the id gives the category `trivy-image-<target>`.
- **Limits are inputs.** A job that calls a reusable workflow cannot set `timeout-minutes`.

## Rejected alternatives

- **One step for each target.** A workflow cannot make steps from an input.
- **A matrix job for each target.** The targets then share no build graph, and each target takes a runner.
- **A composite action that only wraps the build steps.** The owner decision of 2026-12-01 asks for real reusable workflows, not wrappers.
- **One workflow for each image of each repository.** The inputs cover each image.
- **`aquasecurity/trivy-action`.** It scans one image for each step, and the step list of a workflow is fixed. A scan with `docker run` of the pinned image handles all targets in one step.
- **A fixture Dockerfile with an operating system.** A base image can carry a HIGH finding of the day, and the run of this repository would fail with no change of its own. The fixture images hold one file on `scratch`.
