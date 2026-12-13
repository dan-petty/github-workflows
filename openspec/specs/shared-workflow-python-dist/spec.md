# shared-workflow-python-dist Specification

## Purpose

The reusable workflow `python-dist.yml` gives each Python repository one job that builds the wheel and the sdist, writes their checksums, attests them with SLSA build provenance, uploads them to a release and, when the caller asks, publishes the release.

## Requirements

### Requirement: One job builds, checksums, attests and uploads the distributions
The reusable workflow `python-dist.yml` SHALL have the trigger `on: workflow_call` only, and SHALL run one job in the devtools image of `lint.yml`, with the same tag and digest. The job SHALL check out the input `ref`, build the wheel and the sdist with uv, write `dist/SHA256SUMS.txt`, attest the two files with `actions/attest` and no predicate input, and upload the three files to the release of the input `tag`, in this order.

#### Scenario: The order of the steps
- **WHEN** `tests/test-python-dist.sh` runs
- **THEN** it reports the step ids `checkout,build,checksums,attest,upload` in this order, `uv build --python "$PYTHON_VERSION"` with `UV_PYTHON_DOWNLOADS=never`, and `gh release upload --clobber`

#### Scenario: The workflow is valid
- **WHEN** `actionlint`, `zizmor --offline .github/` and `yamllint --strict` run on the files that git tracks
- **THEN** they report no error for `.github/workflows/python-dist.yml`

#### Scenario: The test of the workflow
- **WHEN** `tests/test-python-dist.sh` runs
- **THEN** it exits with code 0 and prints `all checks passed`

### Requirement: The workflow installs no tool and pins each action
Each action of the workflow SHALL be pinned to a commit SHA with its release tag in a comment. The workflow SHALL hold no `setup-uv` or `setup-python` action, no `pip install`, no `apt-get` and no `uv-version`, because the tools come from the devtools image.

#### Scenario: No install step
- **WHEN** `grep -nE 'setup-(uv|python)|pip install|apt-get|uv-version' .github/workflows/python-dist.yml` runs
- **THEN** it prints no line and exits with code 1

### Requirement: The release is published only when the caller asks
The workflow SHALL declare `ref` and `tag` as required `string` inputs, `python-version` as a `string` input with the default `3.14`, `publish` as a `boolean` input with the default `false`, and `runs-on` as a `string` input with an empty default. The step that uploads the files SHALL run `gh release edit --draft=false` after the upload, and only when the input `publish` is `true`.

#### Scenario: The inputs and the gate
- **WHEN** `tests/test-python-dist.sh` runs
- **THEN** it reports each input with its type, its default and its required flag, and that the publish command follows the upload command in the gate `if [ "$PUBLISH" = "true" ]`

### Requirement: The permissions are the least that the job needs
The workflow SHALL set `permissions: {}` at the top level. The job SHALL ask for the permissions `contents: write`, `id-token: write` and `attestations: write` only.

#### Scenario: The permissions
- **WHEN** `tests/test-python-dist.sh` runs
- **THEN** it reports that the workflow permissions are `{}` and that the job permissions are the three of this requirement

### Requirement: An empty runner input keeps the GitHub-hosted runner
When a caller passes no `runs-on` input, or an empty value, the job SHALL run on the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: The release run of a caller
- **WHEN** the release run of dan-petty/devops-cli calls the workflow with `publish: true`
- **THEN** the live check `gh attestation verify <wheel> --repo dan-petty/devops-cli` exits 0, and `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs` gives the label `ubuntu-26.04` for the job `Python distribution`
