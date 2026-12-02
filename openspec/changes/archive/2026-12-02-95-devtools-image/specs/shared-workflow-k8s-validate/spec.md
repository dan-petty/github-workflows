## MODIFIED Requirements

### Requirement: A call with check-targets runs the job Repository checks
`k8s-validate.yml` SHALL declare the `string` inputs `check-targets` and `working-directory` (default `.`), and the `number` input `timeout-minutes` (default 30). The job `Repository checks` SHALL run only when `check-targets` is not empty. The job `Validate` SHALL run when `check-targets` is empty, or when `kustomize-roots`, `helm-charts` or `promtool-rules` is not empty. Each job SHALL use the runner label of `runs-on` and the permission `contents: read` only.

#### Scenario: A call with no check-targets
- **WHEN** `ci.yml` calls `./.github/workflows/k8s-validate.yml` with `kustomize-roots`, `helm-charts` and `promtool-rules` and no `check-targets`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives `K8s run / Validate` with the conclusion `success` and `K8s run / Repository checks` with the conclusion `skipped`

#### Scenario: A call with check-targets only
- **WHEN** `ci.yml` calls `./.github/workflows/k8s-validate.yml` with `check-targets` and none of the inputs of the Validate checks
- **THEN** the live check of the jobs of the run gives `K8s repository checks / Repository checks` with the conclusion `success` and `K8s repository checks / Validate` with the conclusion `skipped`

#### Scenario: The workflow with its new inputs
- **WHEN** `actionlint` and `zizmor --offline .github/` run on the repository
- **THEN** both exit 0

### Requirement: The job runs the lines in order and names a failed line
The job `Repository checks` SHALL run each line of `check-targets` in order, each with `scripts/run-checks.sh` of the commit of the workflow, in `working-directory`. The script SHALL stop at the first line that fails or runs too long, and SHALL write the error `::error title=Check failed::<name> failed with exit status <n>` or `<name> timed out after <n> minutes`.

#### Scenario: Lines in order, with a failed line
- **WHEN** `tests/test-run-checks.sh` runs the script with the lines `first`, `broken` and `second`, whose target `broken` fails
- **THEN** the targets `first` and `broken` run, `second` does not run, and the output names `broken`

#### Scenario: The lines of the fixture
- **WHEN** `ci.yml` calls the workflow with the lines `install-fixture 1`, `check-setup 1` and `scripts/check-script.sh`
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`

### Requirement: The job leaves the workspace of the caller as it is
The job `Repository checks` SHALL remove the checkout of the workflow from the workspace before the first line runs.

#### Scenario: The workspace after the checkout of the script
- **WHEN** `ci.yml` runs the line `scripts/check-script.sh` of the fixture, which fails when `.workflow-source` exists at the root of the repository
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`

## REMOVED Requirements

### Requirement: The job reads no mise config of the caller
**Reason**: The job runs no mise, so no mise config of a caller can reach it.
**Migration**: None.

### Requirement: The job Repository checks installs the tools of the caller
**Reason**: The job runs in the devtools image and installs no tool, so the input `tools` ends.
**Migration**: A caller removes the input `tools`. Its `mise.toml` and `mise.lock` no longer serve this workflow, and a check that needs another tool installs it in a line of `check-targets`.

## ADDED Requirements

### Requirement: Each job runs in the devtools image
The jobs `Validate` and `Repository checks` SHALL run in a container with the devtools image, named as a tag with its digest in `container: image:`, and SHALL call the tools from `PATH`. The jobs SHALL install no package and run no mise.

#### Scenario: The jobs of the fixtures
- **WHEN** `ci.yml` runs the jobs `k8s-validate` and `k8s-repository-checks` on this repository
- **THEN** the live check of the check runs of the head commit gives `K8s run / Validate` and `K8s repository checks / Repository checks` with the conclusion `success`
