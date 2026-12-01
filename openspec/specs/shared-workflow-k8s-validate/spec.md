# shared-workflow-k8s-validate Specification

## Purpose

The reusable workflow `k8s-validate.yml` gives each repository one job that checks its Kubernetes manifests, Helm charts and Prometheus rules, with the tool versions of the release that the repository pins.

## Requirements

### Requirement: The job reads no mise config of the caller
mise in the job `Validate` SHALL read no config file at or above the root of the checkout of the caller. A mise config file of the caller SHALL NOT fail the job, SHALL NOT change a tool of the job, and SHALL NOT set a variable of a step of the job.

#### Scenario: A caller config that the pinned mise refuses
- **WHEN** `MISE_CEILING_PATHS=<root> mise install --locked github:helm-unittest/helm-unittest helm kube-linter kubeconform kustomize promtool trivy yq` runs in a copy of the `mise.toml` and `mise.lock` of this repository in a folder below `<root>`, and the `mise.toml` of `<root>` holds `min_version = "9999.1.0"`
- **THEN** it exits 0

#### Scenario: A caller config that sets the variable of an input
- **WHEN** a head commit holds a root `mise.local.toml` whose `[env]` sets `KUSTOMIZE_ROOTS` to an empty value, and a Kustomize root of the call holds a ConfigMap with a number in its `data`
- **THEN** the live check of the check runs of that commit gives `K8s run / Validate` with the conclusion `failure`

#### Scenario: A run of the job
- **WHEN** `ci.yml` runs the job `k8s-validate` on this repository, which has a root `mise.toml`
- **THEN** the live check of the log of the job, `GET /repos/dan-petty/github-workflows/actions/jobs/<job-id>/logs`, shows no tool in the output of `mise ls` and no run of `mise env`

### Requirement: The render makes a failed chart download again
The render step of the job `Validate` SHALL run `helm repo add`, for an HTTP repository of the first dependency of a chart, and `helm dependency build` of the chart up to three times when one of the two fails. It SHALL stop with a failure after the third failed attempt, and it SHALL name the chart and the number of attempts.

#### Scenario: The first download of a chart fails
- **WHEN** `mise exec -- tests/test-k8s-validate.sh` renders a chart whose chart repository on the loopback address answers the first chart download with the status 618
- **THEN** the render passes after two downloads, and its output names the failed attempt 1 of 3

#### Scenario: Each download of a chart fails
- **WHEN** `mise exec -- tests/test-k8s-validate.sh` renders a chart whose chart repository answers each chart download with the status 618
- **THEN** the render fails after three downloads, and its output names the chart and the 3 attempts

#### Scenario: The first index download of a locked chart fails
- **WHEN** `mise exec -- tests/test-k8s-validate.sh` renders a chart with a `Chart.lock` whose chart repository answers the first download of its index with the status 618
- **THEN** the render passes after one chart download, and its output shows the status 618 of the index

### Requirement: A call with check-targets runs the job Repository checks
`k8s-validate.yml` SHALL declare the `string` inputs `check-targets`, `setup-target`, `tools` and `working-directory` (default `.`), and the `number` input `timeout-minutes` (default 30). The job `Repository checks` SHALL run only when `check-targets` is not empty. The job `Validate` SHALL run when `check-targets` is empty, or when `kustomize-roots`, `helm-charts` or `promtool-rules` is not empty. Each job SHALL use the runner label of `runs-on` and the permission `contents: read` only.

#### Scenario: A call with no check-targets
- **WHEN** `ci.yml` calls `./.github/workflows/k8s-validate.yml` with `kustomize-roots`, `helm-charts` and `promtool-rules` and no `check-targets`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives `K8s run / Validate` with the conclusion `success` and `K8s run / Repository checks` with the conclusion `skipped`

#### Scenario: A call with check-targets only
- **WHEN** `ci.yml` calls `./.github/workflows/k8s-validate.yml` with `check-targets` and none of the inputs of the Validate checks
- **THEN** the live check of the jobs of the run gives `K8s repository checks / Repository checks` with the conclusion `success` and `K8s repository checks / Validate` with the conclusion `skipped`

#### Scenario: The workflow with its new inputs
- **WHEN** `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/` run on the repository
- **THEN** both exit 0

### Requirement: The job Repository checks installs the tools of the caller
The job `Repository checks` SHALL install the mise program that `k8s-validate.yml` pins, and SHALL run `mise install --locked` for each tool of `tools` in `working-directory`, so the `mise.toml` and the `mise.lock` of that folder give the version and the checksum of each tool. It SHALL put the folders of those tools first on `PATH`, and SHALL install no tool when `tools` is empty. It SHALL set `UV_MANAGED_PYTHON=1`, and SHALL run no `setup-uv` action.

#### Scenario: A tool of the lock of the fixture
- **WHEN** the job `K8s repository checks / Repository checks` of `ci.yml` runs the check `check-tool` of `tests/fixtures/repository-checks/Makefile`, with `tools: gojq`
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`, and the target fails when `gojq` is not the install of mise

#### Scenario: A tool that no lock holds
- **WHEN** `MISE_DATA_DIR=<empty-folder> mise install --locked gojq` runs in a copy of `tests/fixtures/repository-checks/` with its `mise.lock` removed
- **THEN** it exits with a status that is not 0

### Requirement: The job runs the lines in order and names a failed line
The job `Repository checks` SHALL run `setup-target` one time and then each line of `check-targets` in order, each with `scripts/run-checks.sh` of the commit of the workflow, in `working-directory`. The script SHALL stop at the first line that fails or runs too long, and SHALL write the error `::error title=Check failed::<name> failed with exit status <n>` or `<name> timed out after <n> minutes`.

#### Scenario: Lines in order, with a failed line
- **WHEN** `tests/test-run-checks.sh` runs the script with the lines `first`, `broken` and `second`, whose target `broken` fails
- **THEN** the targets `first` and `broken` run, `second` does not run, and the output names `broken`

#### Scenario: The lines of the fixture
- **WHEN** `ci.yml` calls the workflow with `setup-target: install-fixture 1` and the lines `check-tool`, `check-setup 1` and `scripts/check-script.sh`
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`

### Requirement: A line is a make target or a script with a time limit
A line of `check-targets` and of `setup-target` SHALL be a make target, or a path with a `/` of an executable file below `working-directory`, and after a space the minutes that the line may run (5 when the line gives none, above 0 and at most 120). The script SHALL check each line before it runs the first one, and SHALL stop the process group of a line at its limit.

#### Scenario: A line that runs too long
- **WHEN** `tests/test-run-checks.sh` runs the script with the line `slow 0.02`, whose target sleeps for 30 s
- **THEN** the script exits 1 before the sleep ends and the output says that `slow` timed out after 0.02 minutes

#### Scenario: A bad line
- **WHEN** `tests/test-run-checks.sh` runs the script with a line that has a bad minutes value, a path out of the folder, an absolute path, a name that starts with a dash or a script that is not executable
- **THEN** the script exits 1 and no line runs

### Requirement: The job leaves the workspace of the caller as it is
The job `Repository checks` SHALL remove the checkout of the workflow from the workspace before the first line runs, and SHALL read the mise config of the caller only through `mise install`, with `env: false` on the mise action.

#### Scenario: The workspace after the checkout of the script
- **WHEN** `ci.yml` runs the line `scripts/check-script.sh` of the fixture, which fails when `.workflow-source` exists at the root of the repository
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`
