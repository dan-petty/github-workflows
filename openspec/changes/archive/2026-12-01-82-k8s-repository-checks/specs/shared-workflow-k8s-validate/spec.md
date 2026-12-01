## ADDED Requirements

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
