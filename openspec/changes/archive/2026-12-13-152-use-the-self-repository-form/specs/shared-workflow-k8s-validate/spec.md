## MODIFIED Requirements

### Requirement: A call with check-targets runs the job Repository checks
`k8s-validate.yml` SHALL declare the `string` inputs `check-targets` and `working-directory` (default `.`), and the `number` input `timeout-minutes` (default 30). The job `Repository checks` SHALL run only when `check-targets` is not empty. The job `Validate` SHALL run when `check-targets` is empty, or when `kustomize-roots`, `helm-charts` or `promtool-rules` is not empty. Each job SHALL use the runner label of `runs-on` and the permission `contents: read` only.

#### Scenario: A call with no check-targets
- **WHEN** `ci.yml` calls `$/.github/workflows/k8s-validate.yml` with `kustomize-roots`, `helm-charts` and `promtool-rules` and no `check-targets`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives `K8s run / Validate` with the conclusion `success` and `K8s run / Repository checks` with the conclusion `skipped`

#### Scenario: A call with check-targets only
- **WHEN** `ci.yml` calls `$/.github/workflows/k8s-validate.yml` with `check-targets` and none of the inputs of the Validate checks
- **THEN** the live check of the jobs of the run gives `K8s repository checks / Repository checks` with the conclusion `success` and `K8s repository checks / Validate` with the conclusion `skipped`

#### Scenario: The workflow with its new inputs
- **WHEN** `actionlint` and `zizmor --offline .github/` run on the repository
- **THEN** both exit 0
