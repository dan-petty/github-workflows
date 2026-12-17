# Tasks

## 1. Select the builder from the image store

Kind: behavior. Reads: `tests/test-image-check.sh`, `scripts/image-check.sh`. Changes: `tests/test-image-check.sh`, `scripts/image-check.sh`, `.github/workflows/image.yml`.

- [x] 1.1 Add the call `docker info` to the fake `docker` of `tests/test-image-check.sh`. Add cases: the containerd image store gives `driver=docker`, the graph driver store gives `driver=docker-container`, and an engine that does not answer fails the step.
  - Verification: `$ tests/test-image-check.sh` exits nonzero on the script of `main`, with a `FAIL` line for the containerd image store
- [x] 1.2 Add the step `driver` to `scripts/image-check.sh`. In `.github/workflows/image.yml`, run it before `docker/setup-buildx-action` and give its output to the input `driver`.
  - Verification: `$ tests/test-image-check.sh`
  - Verification: `$ shellcheck scripts/image-check.sh tests/test-image-check.sh`
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`
- [x] 1.3 In `.github/workflows/image.yml`, give the `name` output of the setup step to the input `builder` of `docker/bake-action`. Reproduce first: on a pull request, a temporary step selects a `docker-container` builder before the setup step, and the log of `Image check` shows `sending tarball` without this task and no such line with it.
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`

## 2. Document the builder

Kind: documents. Reads: `README.md`. Changes: `README.md`.

- [x] 2.1 In the `image.yml` section of `README.md`, add the steps that select and set up the driver, say which image store gives which driver, and name the cache backends of the `docker` driver.
  - Verification: `$ grep -n -F 'containerd image store' README.md`

## Workflow follow-up

- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
- Pending a person: the release that holds the change, because a release stays with a person.
- Pending an agent: after the release, move the pin of `image.yml` in `dan-petty/devops-cli` to the new tag, check that the `Runner Image` log holds no `sending tarball` line and imports the `buildcache` manifests, and measure the mean of 10 runs (dan-petty/devops-cli#10337).
