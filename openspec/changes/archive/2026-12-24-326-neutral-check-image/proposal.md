# Proposal

## Why

The job `K8s check image` of `ci.yml` tests the input `check-image` with the runner image of dan-petty/devops-cli (#326). This repository is layer 1 and devops-cli is layer 3, and a layer may not use a higher one (devops-cli ADR 0063). devops-cli will also move to an organization (dan-petty/devops-cli#5311). Its old image packages go 14 days later, and an image address does not redirect. This check, and with it the required check `CI gate`, would then fail for each pull request that changes `ci.yml`, `k8s-validate.yml` or a fixture.

## What Changes

- The job uses `docker.io/codercom/example-base:ubuntu-resolute-20261221`, a public image that belongs to no repository of dan-petty.
- The target `check-image` of the fixture looks for the user `coder` of that image in place of the command `devops`. The devtools image and the runner have no such user.

The input `check-image` stays as it is: #311 added it for dan-petty/homelab. The change fits one pull request.

## Capabilities

Modifies `shared-workflow-k8s-validate`: one scenario names the kind of the image.

## Impact

- `.github/workflows/ci.yml`, `tests/fixtures/repository-checks/Makefile`
- The job pulls 410 MB and not 2.7 GB.

## Feasibility

- The registry gives the digest of the pin for the dated tag, with an image for amd64 and one for arm64. The user is `coder` with the id 1000, as in the image of today, so the checkout can write only as root.
- The layers hold `bash`, `git`, `make`, `awk`, `grep`, `env` and `timeout`, which the job and `scripts/run-checks.sh` call.
- `scripts/run-checks.sh` with the three lines of the job exits 1 on a host with no user `coder`. It exits 0 as root in the unpacked layers of the pinned image. No job on GitHub ran in this image yet.
- Renovate 45.51.0 finds 79 dependencies in this repository, and the pin of the test image is not one of them.

## Existing Tool Considered

A public image of another project, in place of an own fixture image that this repository would have to build and publish. The change deletes no internal code.
