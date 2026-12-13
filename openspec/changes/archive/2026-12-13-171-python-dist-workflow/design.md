# Design

## Decisions

- **The job runs in the devtools image.** It uses the `container: image:` line of `lint.yml`, so Renovate
  updates it with the other images, and the tools (uv, Python, gh) need no install step. `tests/test-python-dist.sh`
  compares the image line with that of `lint.yml`.
- **uv downloads no interpreter.** The build step sets `UV_PYTHON_DOWNLOADS=never` and `--python` to the input
  `python-version`. The input must name a Python of the image (3.14 or 3.15); another value fails the build.
- **The checksum step runs in `dist/`.** The file has bare file names, so `sha256sum -c SHA256SUMS.txt` works in
  the folder of a download. The shell is bash, so a glob with no file fails the step.
- **The attest step has no predicate input.** The action then writes the SLSA build provenance, the same kind
  as the image provenance of devops-cli.
- **One step uploads and publishes.** `gh release upload --clobber` runs first. `gh release edit --draft=false`
  runs only when `PUBLISH` is `true`, after the upload, and `set -e` stops the step at the first failure. So a
  failed upload never publishes the release.
- **Each input reaches a step only through `env`.** No `run` line holds an expression, so an input cannot inject a
  command (zizmor `template-injection`).
- **The token is `github.token` of the caller.** The workflow sets `permissions: {}`, and the job asks for
  `contents: write`, `id-token: write` and `attestations: write` only.
- **No call in `ci.yml`.** This repository holds no Python project, and a call changes a release.
  `tests/test-python-dist.sh` checks the file offline, and `actionlint` and `zizmor` check it in the job
  Workflows.

## Rejected alternatives

- **`astral-sh/setup-uv` with a `uv-version` input.** It is an install step. The owner decision of 2026-12-02
  allows none in a workflow that publishes no container image.
- **`hynek/build-and-inspect-python-package`.** It uploads only the run artifact `Packages`. It writes no
  checksum file and uploads no release asset, so it covers one part of the need.
- **`gh attestation`.** It has only the subcommands download, trusted-root and verify
  (https://cli.github.com/manual/gh_attestation), so it cannot create an attestation.
- **A composite action that wraps the steps.** The owner decided on 2026-12-01 not to use wrapper-only actions.
