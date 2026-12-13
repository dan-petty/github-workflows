# Proposal: A reusable Python distribution workflow

## Why

Issue #171. The job `assets` of `.github/workflows/publish.yml` of dan-petty/devops-cli builds the wheel and
the sdist with `uv build`, writes `SHA256SUMS.txt`, uploads the files to the draft release and publishes the
release. It makes no attestation, so a user cannot check the wheel with `gh attestation verify`. It also
installs uv with `astral-sh/setup-uv`. The owner decided on 2026-12-01 that each workflow that uses an external
action lives in this repository, also when it has one caller. The owner decided on 2026-12-02 that a workflow
that publishes no container image has no install step: the tools come from the devtools image. This repository
has no workflow for a Python distribution.

## What Changes

- Add `.github/workflows/python-dist.yml` with `on: workflow_call`. Its one job runs in the devtools image of
  `lint.yml`, with the same tag and digest. The job checks out the input `ref`, runs `uv build`, writes
  `dist/SHA256SUMS.txt`, attests the wheel and the sdist with `actions/attest`, and uploads the three files to
  the release of the input `tag`. When the input `publish` is true, the last step then publishes the release.
- The inputs are `ref` and `tag` (required), `python-version` (default `3.14`), `publish` (default `false`) and
  `runs-on`.
- The workflow sets `permissions: {}`. The job asks for `contents: write`, `id-token: write` and
  `attestations: write` only.
- Add `tests/test-python-dist.sh`, which the job Changes output of `ci.yml` runs.
- Add the section `python-dist.yml` with a caller example to `README.md`, and add `gh` to the list of "Tools".
- This repository calls the workflow in no job of `ci.yml`: it holds no Python project, and a call changes a
  release. The live proof is outside this pull request: after the first release run of dan-petty/devops-cli
  (#8898), `gh attestation verify` of the wheel with `--repo dan-petty/devops-cli` exits 0.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-python-dist`: the reusable workflow `python-dist.yml`.

### Modified Capabilities

None.

## Impact

- Code: `.github/workflows/python-dist.yml`, `.github/workflows/ci.yml`, `tests/test-python-dist.sh`,
  `README.md`. A caller sees no change until it calls the workflow.

## Feasibility

- `devtools:1.13.7` (the image of `lint.yml`) holds `uv 0.13.15`, `gh 2.107.0`, `sha256sum`, and
  `/usr/bin/python3.14` and `/usr/bin/python3.15`. `uv python list --only-installed` lists both.
- A run of `UV_PYTHON_DOWNLOADS=never uv build --python 3.14` in that image on a small project builds the wheel
  and the sdist into `dist/`, and `sha256sum -- *.whl *.tar.gz` writes the checksum file.
- `git ls-remote https://github.com/actions/attest refs/tags/v4.2.2` gives the commit
  `1e69f48acb82d1966a394da916b4c1698aa569d6`, with no `^{}` line, so the tag is a commit. `action.yml` of v4.2.2
  has the input `subject-path` with glob and list support and runs on `node24`. The README of the action says
  that a call with no `sbom-path` and no predicate input writes the SLSA build provenance. The input
  `create-storage-record` needs `push-to-registry`, so the job needs no `artifact-metadata: write`.
- `actionlint`, `zizmor --offline .github/` and `yamllint --strict` report no finding on the new workflow.
- The live check needs a release of a caller. It stays in dan-petty/devops-cli#8898.

## Existing Tool Considered

`actions/attest` (MIT, v4.2.2, maintained by GitHub) writes the attestation that `gh attestation verify` reads.
uv, Python, `sha256sum` and gh come from the devtools image, so the change builds no tool. Rejected:
`astral-sh/setup-uv`, an install step that the owner decision of 2026-12-02 does not allow here;
`hynek/build-and-inspect-python-package` (MIT), which builds, inspects and attests, but writes no checksum file
and uploads to no release; `gh attestation`, which has only the subcommands download, trusted-root and verify.
The change deletes no internal code. The job `assets` of devops-cli leaves with #8898.
