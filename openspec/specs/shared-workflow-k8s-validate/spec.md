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
