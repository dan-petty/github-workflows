## RENAMED Requirements
- FROM: `### Requirement: The job reads no mise config of the caller`
- TO: `### Requirement: The jobs read no mise config of the caller`
- FROM: `### Requirement: The job Repository checks installs the tools of the caller`
- TO: `### Requirement: The job Repository checks installs the tools of the library`

## MODIFIED Requirements

### Requirement: The jobs read no mise config of the caller
mise in the jobs `Validate` and `Repository checks` SHALL read no config file at or above the root of the checkout of the caller. A mise config file of the caller SHALL NOT fail a job, SHALL NOT change a tool of a job, and SHALL NOT set a variable of a step of a job.

#### Scenario: A caller config that the pinned mise refuses
- **WHEN** `MISE_CEILING_PATHS=<root> mise install --locked github:helm-unittest/helm-unittest helm kube-linter kubeconform kustomize promtool trivy yq` runs in a copy of the `mise.toml` and `mise.lock` of this repository in a folder below `<root>`, and the `mise.toml` of `<root>` holds `min_version = "9999.1.0"`
- **THEN** it exits 0

#### Scenario: A caller config that sets the variable of an input
- **WHEN** a head commit holds a root `mise.local.toml` whose `[env]` sets `KUSTOMIZE_ROOTS` to an empty value, and a Kustomize root of the call holds a ConfigMap with a number in its `data`
- **THEN** the live check of the check runs of that commit gives `K8s run / Validate` with the conclusion `failure`

#### Scenario: A run of the job
- **WHEN** `ci.yml` runs the job `k8s-validate` on this repository, which has a root `mise.toml`
- **THEN** the live check of the log of the job, `GET /repos/dan-petty/github-workflows/actions/jobs/<job-id>/logs`, shows no tool in the output of `mise ls` and no run of `mise env`

### Requirement: The job Repository checks installs the tools of the library
The job `Repository checks` SHALL install the mise program that `k8s-validate.yml` pins, and SHALL run `mise install --locked` for each tool of `tools` in the checkout of the commit of the workflow, so the `mise.toml` and the `mise.lock` of that commit give the version and the checksum of each tool. It SHALL put the folders of those tools first on `PATH`, and SHALL install no tool when `tools` is empty. It SHALL set `UV_MANAGED_PYTHON=1`, and SHALL run no `setup-uv` action.

#### Scenario: A tool of the lock of the fixture
- **WHEN** the job `K8s repository checks / Repository checks` of `ci.yml` runs the check `check-tool` of `tests/fixtures/repository-checks/Makefile`, with `tools: jq`, and the fixture holds no `mise.toml` and no `mise.lock`
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`, and the target fails when `jq` is not the install of mise

#### Scenario: A tool that no lock holds
- **WHEN** `MISE_DATA_DIR=<empty-folder> mise install --locked jq` runs in a copy of this repository with its `mise.lock` removed
- **THEN** it exits with a status that is not 0

### Requirement: The job leaves the workspace of the caller as it is
The job `Repository checks` SHALL remove the checkout of the workflow from the workspace before the first line runs, after it installed the tools.

#### Scenario: The workspace after the checkout of the script
- **WHEN** `ci.yml` runs the line `scripts/check-script.sh` of the fixture, which fails when `.workflow-source` exists at the root of the repository
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`
