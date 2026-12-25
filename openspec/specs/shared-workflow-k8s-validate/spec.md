# shared-workflow-k8s-validate Specification

## Purpose

The reusable workflow `k8s-validate.yml` gives each repository one job that checks its Kubernetes manifests, Helm charts and Prometheus rules, with the tool versions of the release that the repository pins.

## Requirements

### Requirement: The render makes a failed chart download again
The render step of the job `Validate` SHALL run the repository adds of a chart and `helm dependency build` of the chart up to three times when one of the two fails. It SHALL stop with a failure after the third failed attempt, and it SHALL name the chart and the number of attempts.

#### Scenario: The first download of a chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart whose chart repository on the loopback address answers the first chart download with the status 618
- **THEN** the render passes after two downloads, and its output names the failed attempt 1 of 3

#### Scenario: Each download of a chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart whose chart repository answers each chart download with the status 618
- **THEN** the render fails after three downloads, and its output names the chart and the 3 attempts

#### Scenario: The first index download of a locked chart fails
- **WHEN** `tests/test-k8s-validate.sh` runs the case `the render makes a failed index download of a locked chart again`, which renders a chart that holds a lock file whose chart repository answers the first download of its index with the status 618
- **THEN** the command exits 0, and the render passes after one chart download and shows the status 618 of the index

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
The jobs `Validate` and `Repository checks` SHALL run in a container with the devtools image when the input `container` is true, which is the default, and SHALL run on the runner with no container when it is false. The job `Repository checks` SHALL do so only when `check-image` is empty. The jobs SHALL name the devtools image as a tag with its digest in the string of the image, and SHALL call the tools from `PATH`. The jobs SHALL install no package and run no mise.

#### Scenario: The jobs of the fixtures
- **WHEN** `ci.yml` runs the jobs `k8s-validate` and `k8s-repository-checks` on this repository
- **THEN** the live check of the check runs of the head commit gives `K8s run / Validate` and `K8s repository checks / Repository checks` with the conclusion `success`

#### Scenario: The repository checks with no container
- **WHEN** `ci.yml` calls the workflow with `container: false` and with the line `check-host 1`, whose target tests that the user is not root
- **THEN** the live check of the check runs of the head commit gives `K8s check host / Repository checks` with the conclusion `success`

#### Scenario: Renovate reads each devtools image
- **WHEN** `tests/test-container-input.sh` runs the regex manager of `.github/renovate.json` on each line of `k8s-validate.yml` that names the devtools image
- **THEN** each line gives the image, its tag and its digest

### Requirement: The step kube-linter turns off the checks that the caller names
The workflow `k8s-validate.yml` MUST give each line of the input `kube-linter-exclude` to `kube-linter lint` as `--exclude`, and MUST turn off no other check. An empty input MUST turn off no check. The workflow MUST NOT take an ignore file for kube-linter.

#### Scenario: A named check passes
- **WHEN** The command `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case lints a workload with no liveness probe with `no-liveness-probe` excluded
- **THEN** The case prints `ok   kube-linter: an excluded no-liveness-probe passes`

#### Scenario: A check that the caller does not name still fails
- **WHEN** The command `bash tests/test-k8s-validate.sh` runs in the devtools image, and its case lints the same workload with `no-readiness-probe` excluded
- **THEN** The case prints `ok   kube-linter: a check that is not excluded still fails`

### Requirement: The step trivy reads no ignore file of the caller root
The step `trivy` of `scripts/k8s-validate.sh` MUST run `trivy config` in the work folder of the run, which holds no file of the caller, and MUST give the rendered folder and the file of the input `trivy-ignorefile` as absolute paths. Trivy MUST read no default `.trivyignore` of the caller root.

#### Scenario: A caller root .trivyignore hides no finding
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` from a folder that holds a `.trivyignore` with the ID of a finding of the rendered object, with an empty `TRIVY_IGNORE_FILE`
- **THEN** The case prints `ok   trivy: a caller root .trivyignore hides no finding`, and the step exits 1

#### Scenario: A relative input path applies the ignore file
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` from the folder that holds the `.trivyignore`, with `TRIVY_IGNORE_FILE` set to the relative path of the ignore file of the cases
- **THEN** The case prints `ok   trivy: a relative ignore file path applies`, and the step exits 0

### Requirement: The step trivy notes a caller root ignore file
The step `trivy` of `scripts/k8s-validate.sh` MUST write the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.` when the caller root holds a `.trivyignore` and the input `trivy-ignorefile` is empty.

#### Scenario: The note names the file and the input
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` from a folder that holds a `.trivyignore`, with an empty `TRIVY_IGNORE_FILE`
- **THEN** The case prints `ok   trivy: a caller root .trivyignore gets a note`, and the output holds the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.`

### Requirement: The render checks each downloaded chart against its index digest
The render step of the job `Validate` SHALL compare each chart archive that `helm dependency build` downloaded from an HTTP repository with the SHA-256 digest of the entry of its chart name and version in the repository index, with `sha256sum --check --strict`.

#### Scenario: A chart that agrees with its index
- **WHEN** `tests/test-k8s-validate.sh` runs the case `the render makes a failed chart download again`
- **THEN** the command exits 0, and the output of the render names the archive of the chart with `OK`

### Requirement: A chart with other bytes stops the render
The render step MUST stop with a non-zero exit when the SHA-256 of a downloaded chart archive differs from the digest of its index entry.

#### Scenario: An archive with other bytes than its index digest
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a chart with other bytes than the digest of its index stops the render`, whose repository serves an archive that the test packaged again after it wrote the index
- **THEN** the command exits 0, and the case asserts that the render exits 1 and names the archive with `FAILED`

### Requirement: An index entry with no digest gets a note
The render step SHALL write a note that names the repository, the chart and its version when the index entry of a dependency holds no digest, and SHALL continue the render.

#### Scenario: An index with no digest
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a chart whose index entry has no digest renders`
- **THEN** the command exits 0, and the case asserts that the render exits 0 and writes the note

### Requirement: Every HTTP repository of a chart
The render step of the job `Validate` SHALL run `helm repo add` once for each dependency of the chart file whose repository URL is HTTP or HTTPS, before it runs `helm dependency build` of the chart.

#### Scenario: A locked chart with two HTTP repositories
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a locked chart with two HTTP repositories renders`, whose chart has a lock file and two dependencies with distinct names from two HTTP chart repositories on the loopback address, with the repository configuration and the repository cache of the test in the work folder of the test
- **THEN** the command exits 0, and the render wrote the ConfigMap of each dependency under the render folder of the case

### Requirement: One entry for each repository
The render step MUST run `helm repo add` with the name of the dependency and the URL of its repository, so the file that `HELM_REPOSITORY_CONFIG` names holds one entry for each HTTP repository of the chart file.

#### Scenario: Two dependencies, two entries
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a locked chart with two HTTP repositories renders` and its render ends
- **THEN** the command exits 0, and the file that `HELM_REPOSITORY_CONFIG` names holds two entries whose URLs are the two URLs of the chart file

### Requirement: A repository that is not HTTP
The render step SHALL NOT run `helm repo add` for a dependency whose repository URL is not HTTP or HTTPS.

#### Scenario: A dependency with a file repository
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a test chart renders`, whose dependency has a file repository, with an empty file that `HELM_REPOSITORY_CONFIG` names
- **THEN** the command exits 0, and the file that `HELM_REPOSITORY_CONFIG` names holds no entry

### Requirement: A repository that helm cannot add
The render step MUST stop with a non-zero exit when `helm repo add` fails, and its output MUST name the URL of the repository.

#### Scenario: A repository that refuses the connection
- **WHEN** `tests/test-k8s-validate.sh` runs the case `an unreachable repository stops the render`, with a dependency on `http://localhost:1`
- **THEN** the command exits 0, and the case asserts that the output of the render holds `http://localhost:1`

### Requirement: A second render with one repository config
The render step SHALL run `helm repo add` with `--force-update` for a repository that the file that `HELM_REPOSITORY_CONFIG` names already holds with the same URL.

#### Scenario: Two renders share one configuration
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a second render with one repository configuration passes`, which renders the locked chart twice with one file that `HELM_REPOSITORY_CONFIG` names
- **THEN** the command exits 0, and the file that `HELM_REPOSITORY_CONFIG` names holds two entries after the second render

### Requirement: The step promtool checks the rules of a rendered rule ConfigMap
The step `promtool` of `scripts/k8s-validate.sh` SHALL give each data value with a `.yml` or `.yaml` key of each rendered ConfigMap that has the label `prometheus-rule: "true"` to `promtool check rules` on standard input. It SHALL print the file name before each check.

#### Scenario: A malformed rule in a rendered rule ConfigMap stops the step
- **WHEN** `tests/test-k8s-validate.sh` writes a ConfigMap with the label `prometheus-rule: "true"` and a malformed rule into the render folder and runs `env -u PROMTOOL_RULES RENDERED=<folder> scripts/k8s-validate.sh promtool`
- **THEN** the command exits non-zero and its output names the file, and it exits 0 when the same ConfigMap holds a valid rule

### Requirement: The step promtool checks the rules of a rendered PrometheusRule
The step `promtool` of `scripts/k8s-validate.sh` SHALL give the `.spec` of each rendered `PrometheusRule` object to `promtool check rules` on standard input. It SHALL print the file name before each check.

#### Scenario: A malformed rule in a rendered PrometheusRule stops the step
- **WHEN** `tests/test-k8s-validate.sh` writes a `PrometheusRule` with a malformed rule into the render folder and runs `env -u PROMTOOL_RULES RENDERED=<folder> scripts/k8s-validate.sh promtool`
- **THEN** the command exits non-zero and its output names the file, and it exits 0 when the object holds a valid rule

### Requirement: The step promtool ignores a ConfigMap without the rule label
The step `promtool` of `scripts/k8s-validate.sh` SHALL check no data value of a rendered ConfigMap that lacks the label `prometheus-rule: "true"`. It SHALL exit 0 when the folder of rendered objects holds no rule object and the input `promtool-rules` is empty.

#### Scenario: A ConfigMap without the label passes the step
- **WHEN** `tests/test-k8s-validate.sh` runs the step on a ConfigMap with no such label whose data holds a malformed rule, and on an empty render folder
- **THEN** both commands exit 0

### Requirement: The workflow takes the severity that fails trivy config
`.github/workflows/k8s-validate.yml` SHALL declare the string input `trivy-severity` with the default `HIGH,CRITICAL`, and the job `Validate` SHALL give its value to the step `Run trivy config` as `TRIVY_SEVERITY`. With the input unset, the step SHALL fail on a HIGH or a CRITICAL finding, as it does with no such input.

#### Scenario: actionlint accepts the input
- **WHEN** an agent runs `actionlint`, `shellcheck scripts/k8s-validate.sh tests/test-k8s-validate-trivy.sh`, `zizmor --offline .github/` and `yamllint --strict .github/workflows/k8s-validate.yml` in the devtools image
- **THEN** each command exits 0

#### Scenario: The default call of the fixture still passes
- **WHEN** `ci.yml` calls `$/.github/workflows/k8s-validate.yml` with no `trivy-severity`
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the step `Run trivy config` of `K8s run / Validate` the conclusion `success`

### Requirement: The step trivy fails on the severities that the caller selects
The step `trivy` of `scripts/k8s-validate.sh` SHALL fail on a finding of the severities of `TRIVY_SEVERITY` only: `HIGH,CRITICAL` when the value is empty or unset, or `CRITICAL`. It SHALL stop with a failure that names the value when `TRIVY_SEVERITY` is another value.

#### Scenario: An unset value fails on a HIGH finding
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY` unset on a render whose findings are HIGH only
- **THEN** The case prints `ok   trivy: the default severity fails on a HIGH finding`, and the step exits 1

#### Scenario: A HIGH finding passes a CRITICAL gate
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render whose findings are HIGH only
- **THEN** The case prints `ok   trivy: a HIGH finding passes with TRIVY_SEVERITY=CRITICAL`, and the step exits 0

#### Scenario: A CRITICAL finding fails a CRITICAL gate
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render that holds the CRITICAL finding KSV-0041
- **THEN** The case prints `ok   trivy: a CRITICAL finding fails with TRIVY_SEVERITY=CRITICAL`, and the step exits 1

#### Scenario: A value that the step does not select
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY` of `MEDIUM,HIGH,CRITICAL` and of `CRITCAL`
- **THEN** The case prints `ok   trivy: a value that the step does not select stops the step`, and the step exits 1 with its output naming the value

### Requirement: The step trivy keeps each finding of the render in its log
The step `trivy` of `scripts/k8s-validate.sh` SHALL print each HIGH and CRITICAL finding of the render in its output for either value of `TRIVY_SEVERITY`, and SHALL print each CRITICAL finding once.

#### Scenario: A HIGH finding reaches the log under a CRITICAL gate
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render whose findings are HIGH only
- **THEN** The output of the step holds `KSV-0014 (HIGH)`, and the step exits 0

#### Scenario: A CRITICAL finding reaches the log when the gate fails
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` with `TRIVY_SEVERITY=CRITICAL` on the render that holds the CRITICAL finding KSV-0041
- **THEN** The output of the step holds one line `KSV-0041 (CRITICAL)`, and the step exits 1

### Requirement: The job Repository checks runs in the image that the caller gives
`k8s-validate.yml` SHALL declare the `string` input `check-image`, empty by default. When it is not empty, the job `Repository checks` SHALL run in a container with that image as root, and the input `container` SHALL NOT apply to the job. When the value holds no `@sha256:`, the job SHALL NOT start that image, and its first step SHALL fail the job for each value that does not end with a SHA-256 digest. The job `Validate` SHALL NOT read the input.

#### Scenario: An image whose user is not root
- **WHEN** `ci.yml` calls the workflow with `check-image` set to a public image of another project with the user 1000 and with the line `check-image 1`, whose target finds a user that only that image has and tests that it runs as root
- **THEN** the live check of the check runs of the head commit gives `K8s check image / Repository checks` with the conclusion `success`

#### Scenario: An image with no digest
- **WHEN** `tests/test-container-input.sh` evaluates the image of the job and runs its first step with `example.com/tools:1.0`
- **THEN** the image is the devtools image, or empty with `container: false`, and the step exits 1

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
