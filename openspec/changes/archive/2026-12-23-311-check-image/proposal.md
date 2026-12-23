# Proposal

## Why

The job `Repository checks` of `k8s-validate.yml` runs the make targets of a caller, but only with the
tools of the devtools image (#311). Two targets of dan-petty/homelab need the `devops` command at one
exact release, which the runner image of devops-cli holds and the devtools image does not. A caller job
holds no `actions/checkout`, because external actions stay in this library, so the caller cannot run these
targets in CI (dan-petty/homelab#1083, dan-petty/homelab#1865).

## What Changes

- `k8s-validate.yml` takes the optional `string` input `check-image`. The job `Repository checks` runs in that
  image. Empty, the default, keeps the devtools image, so no current caller sees a change.
- The container of the job runs as root. An image with no digest never starts, and the first step fails the job.
- The regex manager of `.github/renovate.json` reads the devtools image also from the new line.
- `ci.yml` calls the workflow with an image whose user is not root, and with `container: false`.
- `tests/test-container-input.sh` and `README.md` cover the input.

The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: the job `Repository checks` can run in an image of the caller.

## Impact

- `.github/workflows/k8s-validate.yml`, `.github/workflows/ci.yml`, `.github/renovate.json`
- `tests/test-container-input.sh`, `tests/fixtures/repository-checks/Makefile`
- `README.md`

## Feasibility

The premise holds. Confirmed on 2026-12-23 with
`ghcr.io/dan-petty/devops-cli/runner:v0.420.3@sha256:119d318e0feeecac93a18936d419b054e35a7bf9028d411e2dad38e25ac1661f`
and a checkout of dan-petty/homelab, with the environment and the mounts of a job container:

- A pull with no login reads the image. It holds bash, git, make, awk, grep and coreutils.
- The user of the image is `1000:1000`. A `touch` in the mounted `/__w/_temp` of another user gives
  `Permission denied`, so the checkout cannot run as that user. With `--user root` it can.
- As root, `scripts/run-checks.sh` runs `k8s-dashboards` and `k8s-service-dashboards` with exit 0 in 9 s.
  With one generated dashboard edited by hand, `k8s-service-dashboards` names the file and the script exits 1.
- An empty `image` in the mapping form of `container` starts no container: `ConvertToJobContainer` of
  actions/runner returns `null` for an empty image (`PipelineTemplateConverter.cs`).

## Existing Tool Considered

The GitHub Actions key `jobs.<job_id>.container` covers the need, with an expression for its `image` and with
its `options`. The job `Repository checks` and `scripts/run-checks.sh` already do the checkout, the order, the
time limits and the report. The change adds one input and no workflow and no script. It deletes no
internal code.
