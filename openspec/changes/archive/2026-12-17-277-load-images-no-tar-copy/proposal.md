# Proposal

## Why

`image.yml` builds in a `docker-container` builder of `docker/setup-buildx-action` with `load: true`, so the build copies each image to the Docker Engine of the runner as a tar file (#277). The copy is one cause of the slow `Runner Image` job of `dan-petty/devops-cli`, which averages more than its limit of 360 s (dan-petty/devops-cli#10337).

## What Changes

- Add the step `driver` to `scripts/image-check.sh`. It selects the Buildx driver `docker` when the Docker Engine uses the containerd image store, and `docker-container` if it does not.
- Give that driver to `docker/setup-buildx-action` in `.github/workflows/image.yml`, and the builder of that step to `docker/bake-action`. No input, permission or job name changes.
- A bake file with an `s3` or `azblob` cache no longer works on a runner with the containerd image store. No caller names one: `dan-petty/devops-cli` names `registry` caches only, and the fixture names none.
- Extend `tests/test-image-check.sh` with the cases of the step.
- Update the `image.yml` section of `README.md`, also with the cache backends of the `docker` driver.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-image`: the image store of the runner selects the builder of the build.

## Impact

- `.github/workflows/image.yml`
- `scripts/image-check.sh`
- `tests/test-image-check.sh`
- `README.md`

## Dependencies

None.

## Feasibility

Confirmed on 2026-12-17 with job logs of `dan-petty/devops-cli` on `ubuntu-26.04` (runner image `20261129.15.1`, Docker Engine 29.4.2, `driver-type: io.containerd.snapshotter.v1`). The two jobs build the targets `runner` and `mcp-server` of one bake file with the same `docker buildx bake ... --load` command.

- Job 154640015649 calls `image.yml`. It uses the `docker-container` driver and shows `sending tarball` with 16.1 s and 73.4 s. Its post step takes 43 s to remove the builder container.
- Job 153568039875 is the former job of `ci.yml`. It uses the `docker` driver. It imports the `buildcache` manifest of both targets from `ghcr.io`, shows their dependency stages as `CACHED`, shows no `sending tarball` line and removes no builder.
- The Docker documentation says that the `docker` driver supports a `registry` cache only with the [containerd image store](https://docs.docker.com/build/cache/backends/), and that Docker Engine 29 uses that store on a new installation only. An [upgraded engine keeps its old store](https://docs.docker.com/engine/storage/containerd/).

## Existing Tool Considered

`docker/setup-buildx-action`, which the workflow already uses, takes the input `driver`, and `docker info` reports the image store. The change adds no tool and builds no replacement of one. `docker/setup-docker-action` can turn on the containerd image store, but it installs a second engine on the runner, and `ubuntu-26.04` needs none. The change deletes no file.
