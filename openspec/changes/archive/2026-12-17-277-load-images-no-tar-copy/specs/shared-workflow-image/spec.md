## ADDED Requirements

### Requirement: Builder of the image store
The script `scripts/image-check.sh` SHALL select the Buildx driver `docker` when the Docker Engine uses the containerd image store, and `docker-container` for another image store, and `.github/workflows/image.yml` SHALL give that driver to `docker/setup-buildx-action` before the build, and the `name` output of that step to the input `builder` of `docker/bake-action`. The step SHALL fail when the engine does not answer.

#### Scenario: The containerd image store
- **WHEN** `tests/test-image-check.sh` runs the step `driver` with a fake docker whose `info` shows `io.containerd.snapshotter.v1`
- **THEN** the step exits 0 and prints the line `driver=docker`

#### Scenario: The graph driver store
- **WHEN** `tests/test-image-check.sh` runs the step `driver` with a fake docker whose `info` shows no containerd snapshotter
- **THEN** the step exits 0 and prints the line `driver=docker-container`

#### Scenario: An engine that does not answer
- **WHEN** `tests/test-image-check.sh` runs the step `driver` with a fake docker whose `info` exits 1
- **THEN** the step exits with a failure

#### Scenario: No tar copy on the hosted runner
- **WHEN** `image-caller.yml` runs on a pull request that changes `.github/workflows/image.yml`
- **THEN** the live read of the log of the job `Image / Image` shows the Buildx driver `docker`, a `docker buildx bake` command with `--builder default` and no line that holds `sending tarball`
