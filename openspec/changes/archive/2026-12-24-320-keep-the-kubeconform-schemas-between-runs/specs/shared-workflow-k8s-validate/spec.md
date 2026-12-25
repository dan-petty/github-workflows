## ADDED Requirements

### Requirement: The step kubeconform keeps its schemas in a cache folder
The step `kubeconform` of `scripts/k8s-validate.sh` SHALL make the folder `KUBECONFORM_CACHE` before it starts kubeconform, and SHALL give that folder to kubeconform with `-cache`. When `KUBECONFORM_CACHE` is empty, the step SHALL use a folder in the temporary work folder of the run.

#### Scenario: KUBECONFORM_CACHE names a folder that does not exist
- **WHEN** `tests/test-k8s-validate.sh` runs the step with `KUBECONFORM_CACHE` set to a folder that does not exist, and with a kubeconform on `PATH` that fails when the folder of `-cache` does not exist at its start
- **THEN** the step exits 0, and that kubeconform got the folder of `KUBECONFORM_CACHE`

#### Scenario: KUBECONFORM_CACHE is empty
- **WHEN** `tests/test-k8s-validate.sh` runs the step with `KUBECONFORM_CACHE` empty, `TMPDIR` set to a folder of the test, and the same kubeconform on `PATH`
- **THEN** the step exits 0, and that kubeconform got a folder below `TMPDIR`

### Requirement: A run with a full cache downloads no schema
The step `kubeconform` SHALL send no request to a schema host when the cache folder holds the schema of each rendered resource. This SHALL hold for a built-in kind, a custom resource and a `CustomResourceDefinition`.

#### Scenario: The network is blocked and the cache is full
- **WHEN** `tests/test-k8s-validate.sh` runs the step on a `ConfigMap`, a `RecurringJob` of `longhorn.io/v1beta2` and a `CustomResourceDefinition`, with their schemas in the cache folder and a proxy that refuses each connection
- **THEN** the step exits 0, and its summary says `Valid: 3, Invalid: 0, Errors: 0, Skipped: 0`

### Requirement: A resource with no schema fails the step
The step `kubeconform` SHALL exit with an error when it finds no schema of a rendered resource in the cache folder or at a schema location.

#### Scenario: One resource has no schema
- **WHEN** `tests/test-k8s-validate.sh` runs the step on a `Widget` of `example.com/v1`, and the host answers 404 to each schema location
- **THEN** the step exits 1, and its output says `could not find schema for Widget`

#### Scenario: The host refuses one schema
- **WHEN** `tests/test-k8s-validate.sh` adds a `Widget` of `example.com/v1` to the resources of the full cache and runs the step with the same proxy
- **THEN** the step exits 1, its output names the `Widget`, and the other 3 resources are valid

### Requirement: The job Validate keeps the schemas between runs for one week at most
The job `Validate` of `k8s-validate.yml` SHALL restore the folder `KUBECONFORM_CACHE` before the step `Run kubeconform` from a cache of the same ISO week only. It SHALL save the folder after the step under a new key when the folder holds a schema that the restored cache does not hold, also when the step failed. A failure of the cache service SHALL NOT fail the job.

#### Scenario: The workflow with the cache steps
- **WHEN** `actionlint`, `zizmor --offline .github/` and `pre-commit run check-yaml --all-files` run on the repository
- **THEN** each command exits 0

#### Scenario: A second run of the job
- **WHEN** the job `K8s run / Validate` of `ci.yml` runs 2 times on one branch in one week
- **THEN** the live check `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/attempts/<n>/jobs` gives the step `Save the schema cache` the conclusion `success` in the first run and `skipped` in the second run
