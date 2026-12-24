## ADDED Requirements

### Requirement: The step kubeconform passes the cache folder to kubeconform
The step `kubeconform` of `scripts/k8s-validate.sh` SHALL create the folder named by `KUBECONFORM_CACHE` when it does not exist, and SHALL pass that folder to kubeconform with `-cache` when `KUBECONFORM_CACHE` is set.

#### Scenario: KUBECONFORM_CACHE is set
- **WHEN** `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case runs the step `kubeconform` with `KUBECONFORM_CACHE` set to a folder and a fake kubeconform on `PATH` that prints its arguments
- **THEN** the case prints `ok   kubeconform receives the folder of KUBECONFORM_CACHE with -cache`, the arguments hold `-cache` and the path of that folder, and the folder exists

### Requirement: The step kubeconform uses a folder of the work folder when KUBECONFORM_CACHE is empty
The step `kubeconform` of `scripts/k8s-validate.sh` SHALL pass kubeconform a folder in the temporary work folder of the run with `-cache` when `KUBECONFORM_CACHE` is empty or unset.

#### Scenario: KUBECONFORM_CACHE is unset
- **WHEN** `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case runs the step `kubeconform` with `KUBECONFORM_CACHE` unset, `TMPDIR` set to a folder of the test and a fake kubeconform on `PATH` that prints its arguments
- **THEN** the case prints `ok   kubeconform uses a folder of the temporary work folder when KUBECONFORM_CACHE is empty`, and the arguments hold `-cache` and a path below that `TMPDIR`

### Requirement: A full cache needs no schema download
A run of the step `kubeconform` with a cache folder that holds the schema of each rendered resource MUST exit 0 and MUST add no file to the cache, also when the schema hosts refuse every connection.

#### Scenario: The cache holds every schema and the network is blocked
- **WHEN** `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case writes the ConfigMap schema into the cache under the SHA-256 of its URL and runs the step `kubeconform` with `KUBECONFORM_CACHE` set to that cache and `HTTPS_PROXY` and `HTTP_PROXY` set to `http://127.0.0.1:1`
- **THEN** the case prints `ok   kubeconform with a full cache needs no download`, the step exits 0, and the cache holds one file

### Requirement: A resource with no schema fails the step
A run of the step `kubeconform` on a rendered resource whose schema is in neither the cache nor a reachable schema location MUST exit non-zero.

#### Scenario: The cache is empty and the network is blocked
- **WHEN** `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case runs the step `kubeconform` on a `Widget` manifest of `example.com/v1` with `KUBECONFORM_CACHE` set to an empty folder and `HTTPS_PROXY` and `HTTP_PROXY` set to `http://127.0.0.1:1`
- **THEN** the case prints `ok   kubeconform fails on a resource with no schema`, and the step exits 1

### Requirement: The job Validate keeps the kubeconform cache between runs
The job `Validate` of `k8s-validate.yml` SHALL restore the folder of `KUBECONFORM_CACHE` before the step `Run kubeconform` and SHALL save it after the job with `actions/cache`. The cache key SHALL hold the ISO week of the run, and a restore-key prefix SHALL restore the latest cache of an earlier week.

#### Scenario: The workflow is valid
- **WHEN** `actionlint`, `zizmor --offline .github/`, `yamllint --strict .github/workflows/k8s-validate.yml` and `pre-commit run check-yaml --all-files` run on the repository in the devtools image
- **THEN** each command exits 0

#### Scenario: The cache step of the job
- **WHEN** `ci.yml` calls `$/.github/workflows/k8s-validate.yml` and its job `Validate` ends
- **THEN** the live check of the steps of the job, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the step `Cache the kubeconform schemas` the conclusion `success`, and the live check of the caches, `GET /repos/dan-petty/github-workflows/actions/caches`, lists a cache whose key starts `kubeconform-Linux-` and ends with the ISO week of the run
