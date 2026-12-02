# shared-workflow-k8s-validate Specification

## Purpose

The reusable workflow `k8s-validate.yml` gives each repository one job that checks its Kubernetes manifests, Helm charts and Prometheus rules, with the tool versions of the release that the repository pins.

## Requirements

### Requirement: The render makes a failed chart download again
The render step of the job `Validate` SHALL run `helm repo add`, for an HTTP repository of the first dependency of a chart, and `helm dependency build` of the chart up to three times when one of the two fails. It SHALL stop with a failure after the third failed attempt, and it SHALL name the chart and the number of attempts.

#### Scenario: The first download of a chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart whose chart repository on the loopback address answers the first chart download with the status 618
- **THEN** the render passes after two downloads, and its output names the failed attempt 1 of 3

#### Scenario: Each download of a chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart whose chart repository answers each chart download with the status 618
- **THEN** the render fails after three downloads, and its output names the chart and the 3 attempts

#### Scenario: The first index download of a locked chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart with a `Chart.lock` whose chart repository answers the first download of its index with the status 618
- **THEN** the render passes after one chart download, and its output shows the status 618 of the index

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

### Requirement: A line is a make target or a script with a time limit
A line of `check-targets` SHALL be a make target, or a path with a `/` of an executable file below `working-directory`, and after a space the minutes that the line may run (5 when the line gives none, above 0 and at most 120). The script SHALL check each line before it runs the first one, and SHALL stop the process group of a line at its limit.

#### Scenario: A line that runs too long
- **WHEN** `tests/test-run-checks.sh` runs the script with the line `slow 0.02`, whose target sleeps for 30 s
- **THEN** the script exits 1 before the sleep ends and the output says that `slow` timed out after 0.02 minutes

#### Scenario: A bad line
- **WHEN** `tests/test-run-checks.sh` runs the script with a line that has a bad minutes value, a path out of the folder, an absolute path, a name that starts with a dash or a script that is not executable
- **THEN** the script exits 1 and no line runs

### Requirement: The job leaves the workspace of the caller as it is
The job `Repository checks` SHALL remove the checkout of the workflow from the workspace before the first line runs.

#### Scenario: The workspace after the checkout of the script
- **WHEN** `ci.yml` runs the line `scripts/check-script.sh` of the fixture, which fails when `.workflow-source` exists at the root of the repository
- **THEN** the live check of the check runs of the head commit gives `K8s repository checks / Repository checks` with the conclusion `success`

### Requirement: Each job runs in the devtools image
The jobs `Validate` and `Repository checks` SHALL run in a container with the devtools image, named as a tag with its digest in `container: image:`, and SHALL call the tools from `PATH`. The jobs SHALL install no package and run no mise.

#### Scenario: The jobs of the fixtures
- **WHEN** `ci.yml` runs the jobs `k8s-validate` and `k8s-repository-checks` on this repository
- **THEN** the live check of the check runs of the head commit gives `K8s run / Validate` and `K8s repository checks / Repository checks` with the conclusion `success`

### Requirement: The egress check runs on NetworkPolicy objects only
The custom check `network-policy-egress-alone` in `.kube-linter.yaml` MUST set `scope.objectKinds` to `[NetworkPolicy]`, so that kube-linter runs its CEL expression on NetworkPolicy objects only. The check MUST keep the test `object.kind == "NetworkPolicy"` in the expression, and it MUST report a NetworkPolicy that has egress rules and the type Ingress.

#### Scenario: The scoped check still refuses a NetworkPolicy with egress rules and the type Ingress
- **WHEN** The command `bash tests/test-kube-linter-config.sh` runs in the devtools image, and its case `both-types-with-egress` lints a NetworkPolicy with the types Ingress and Egress and one egress rule
- **THEN** The command exits 0, the case prints `ok both-types-with-egress`, and the last line reads `10 of 10 cases passed`

#### Scenario: The scoped check admits an egress-only NetworkPolicy
- **WHEN** The command `bash tests/test-kube-linter-config.sh` runs in the devtools image, and its case `egress-only` lints a NetworkPolicy with the type Egress only and one egress rule
- **THEN** The command exits 0, the case prints `ok egress-only`, and the last line reads `10 of 10 cases passed`
