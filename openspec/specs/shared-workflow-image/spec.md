# shared-workflow-image Specification

## Purpose

The reusable workflow `image.yml` gives each repository one job that builds the container images of a bake file, smoke tests them and scans them with Trivy, and uploads the findings to code scanning.

## Requirements

### Requirement: Workflow call interface
`.github/workflows/image.yml` SHALL declare `on: workflow_call` with the inputs `bake-file`, `targets`, `smoke-dockerfile`, `smoke-command`, `report-only-targets`, `gate-severity`, `java-db`, `runs-on`, `timeout-minutes`, `build-timeout-minutes` and `scan-timeout-minutes`, and SHALL run one job for all targets of a call.

#### Scenario: actionlint accepts the new workflow
- **WHEN** an agent runs `actionlint` in the devtools image
- **THEN** actionlint exits with status 0 and reports no error for `.github/workflows/image.yml` and `.github/workflows/image-caller.yml`

### Requirement: Pinned actions and Trivy image
The workflow SHALL pin each external action to a full commit SHA with the release tag in a comment, and SHALL run Trivy from an image reference that ends in a `sha256:` digest.

#### Scenario: zizmor finds no unpinned use
- **WHEN** an agent runs `zizmor --offline .github/` in the devtools image
- **THEN** zizmor exits with status 0 and reports no `unpinned-uses` finding for `.github/workflows/image.yml`

#### Scenario: The digest matches the live tag
- **WHEN** an agent reads the Trivy tag from `.github/workflows/image.yml` and runs `docker buildx imagetools inspect ghcr.io/aquasecurity/trivy:<tag> --format '{{.Manifest.Digest}}'`
- **THEN** the command prints the `sha256:` digest that ends the Trivy reference in the workflow

### Requirement: Caller workflow
The repository SHALL add `.github/workflows/image-caller.yml`, which calls `$/.github/workflows/image.yml` of the same commit on each pull request that changes it, in the form of `pr-title-caller.yml`.

#### Scenario: The caller runs on the pull request
- **WHEN** the pull request that adds the workflow runs its checks
- **THEN** the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the job `Image / Image` the conclusion `success`, with the steps of the build, the smoke stage, the smoke command, the scan and the upload

### Requirement: Build and load the targets
The workflow SHALL build and load each target of the input `targets` from the input `bake-file` with `docker/bake-action`, with `load: true` and `push: false`, and SHALL add no `cache-to`.

#### Scenario: The caller builds two test targets
- **WHEN** `image-caller.yml` runs on a pull request that changes `.github/workflows/image.yml`
- **THEN** the live check of the jobs of the run gives the step `Build and load the targets` the conclusion `success`

### Requirement: Tag of each target
The script `scripts/image-check.sh` SHALL read the first tag of each target from the output of `docker buildx bake --print`, and SHALL refuse a target name that holds a character other than a letter, a digit, `-` and `_`, and an empty list of targets.

#### Scenario: One tag for each target
- **WHEN** `tests/test-image-check.sh` runs the step `tags` with the targets `alpha` and `beta-app` and a fake docker
- **THEN** the file of the tags holds one line with the tag of each target

#### Scenario: A wrong target name
- **WHEN** `tests/test-image-check.sh` runs the step `tags` with the target `alpha;rm` and with no target
- **THEN** each run exits with a failure

### Requirement: Smoke stage
When `smoke-dockerfile` is set, the workflow MUST build the stage `<target>-smoke` of that file for each target, with the build argument `<TARGET>_IMAGE` set to the image tag. `<TARGET>` is the target name in upper case, with `_` in place of `-`.

#### Scenario: The argument name of a target with a hyphen
- **WHEN** `tests/test-image-check.sh` runs the step `smoke-build` for the target `beta-app` with a fake docker
- **THEN** the docker log shows the stage `beta-app-smoke` with the build argument `BETA_APP_IMAGE`

#### Scenario: A failed stage
- **WHEN** `tests/test-image-check.sh` runs the step `smoke-build` and the build of one stage fails
- **THEN** the step exits with a failure

#### Scenario: No smoke Dockerfile
- **WHEN** `tests/test-image-check.sh` runs the step `smoke-build` with an empty `SMOKE_DOCKERFILE`
- **THEN** the step exits 0 and the docker log shows no build

### Requirement: Smoke command
When `smoke-command` is set, the workflow MUST run that command once for each target with `TARGET` and `IMAGE_REF` in the environment, and MUST pass each input to `run` through `env`.

#### Scenario: One run for each target
- **WHEN** `tests/test-image-check.sh` runs the step `smoke-command` with two targets
- **THEN** the command runs once for each target, with `TARGET` and `IMAGE_REF` set, in the caller folder

#### Scenario: A failed command
- **WHEN** `tests/test-image-check.sh` runs the step `smoke-command` with the command `exit 3`
- **THEN** the step exits with a failure

#### Scenario: zizmor finds no template injection
- **WHEN** an agent runs `zizmor --offline .github/` in the devtools image
- **THEN** zizmor reports no `template-injection` finding for `.github/workflows/image.yml`

### Requirement: Scan and upload
The workflow SHALL scan each built image with Trivy at the same time, write one SARIF file for each target with `automationDetails.id` set to `trivy-image-<target>/`, and upload the folder with `github/codeql-action/upload-sarif`, also when a scan failed. The scan SHALL use the file `.trivyignore.yaml` of the caller when it exists.

#### Scenario: The id of each file
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for two targets with a fake docker
- **THEN** each SARIF file has the id `trivy-image-<target>/`

#### Scenario: The ignore file
- **WHEN** `tests/test-image-check.sh` runs the step `scan` in a folder with a `.trivyignore.yaml`, and in a folder with none
- **THEN** the docker log shows `--ignorefile` for the first run only

#### Scenario: One code scanning analysis for each target
- **WHEN** `image-caller.yml` runs on a pull request that changes `.github/workflows/image.yml`
- **THEN** `GET /repos/dan-petty/github-workflows/code-scanning/analyses` lists one analysis for each test target with the category `trivy-image-<target>`

### Requirement: Report-only targets and the gate
A target in `report-only-targets` SHALL get no scan with `--exit-code 1`. Each other target SHALL get a gate scan with `--exit-code 1`. A failed gate scan, a scan that did not finish and a scan with no result SHALL fail the job only after the SARIF upload.

#### Scenario: The exit codes
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with one report-only target
- **THEN** the docker log shows `--exit-code 0` for that target and `--exit-code 1` for the other, and the step exits 0

#### Scenario: A gate target with a finding
- **WHEN** `tests/test-image-check.sh` runs the step `gate` after a scan in which a gate target has a finding
- **THEN** the step exits with a failure and its message names that target

#### Scenario: A report-only target with a finding
- **WHEN** `tests/test-image-check.sh` runs the step `gate` after a scan in which only the report-only target has a finding
- **THEN** the step exits 0

#### Scenario: A scan that cannot run
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with a report-only target whose scan cannot run
- **THEN** the step `gate` exits with a failure

#### Scenario: A scan with no result
- **WHEN** `tests/test-image-check.sh` runs the step `gate` with no scan
- **THEN** the step exits with a failure

### Requirement: Job and step timeouts
The workflow SHALL set the job timeout from `timeout-minutes`, the timeout of the build steps from `build-timeout-minutes` and the timeout of the scan step from `scan-timeout-minutes`.

#### Scenario: actionlint accepts the timeout keys
- **WHEN** an agent runs `actionlint` in the devtools image
- **THEN** actionlint exits with status 0 and reports no error for the `timeout-minutes` key of the job and of the steps

### Requirement: README section
`README.md` SHALL name the workflow, its inputs and the permissions that a caller grants, in the section `image.yml` of the part `Call the reusable workflows`.

#### Scenario: The README holds the section
- **WHEN** an agent runs `grep -n 'image.yml' README.md`
- **THEN** the command prints the lines of the section that name `.github/workflows/image.yml`, its inputs and the caller permissions `contents: read` and `security-events: write`

### Requirement: The release holds the workflow
After the release that holds the workflow, the released tag MUST hold `.github/workflows/image.yml`.

#### Scenario: The released tag holds the workflow
- **WHEN** an agent runs `devops gh api repos/dan-petty/github-workflows/contents/.github/workflows/image.yml?ref=vX.Y.Z` after the tag push and no later than 90 days after it
- **THEN** the command returns the workflow file, and `dan-petty/devops-cli#7330` can call `dan-petty/github-workflows/.github/workflows/image.yml@vX.Y.Z`

### Requirement: Trivy config isolation
The scan step of `scripts/image-check.sh` SHALL pass `--config /dev/null` to every Trivy image invocation, including the database download.

#### Scenario: Every Trivy invocation ignores the caller config
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each Trivy invocation, and the scan of `beta-app` finds a defect
- **THEN** the docker log shows `--config /dev/null` on the `--download-db-only` invocation, on the SARIF scan of `alpha` and `beta-app`, and on the table scan of `beta-app`

### Requirement: Vulnerability scanner only
The scan step SHALL pass `--scanners vuln` to each Trivy image target scan.

#### Scenario: Secret scanning is off
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each Trivy invocation, and the scan of `beta-app` finds a defect
- **THEN** the docker log shows `--scanners vuln` on the SARIF scan of `alpha` and `beta-app`, and on the table scan of `beta-app`

### Requirement: Ignore unfixed findings
The scan step SHALL pass `--ignore-unfixed` to each Trivy image target scan.

#### Scenario: An unfixed finding does not fail the gate
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each Trivy invocation, and the scan of `beta-app` finds a defect
- **THEN** the docker log shows `--ignore-unfixed` on the SARIF scan of `alpha` and `beta-app`, and on the table scan of `beta-app`

### Requirement: Findings table on failure
The scan step SHALL run a Trivy image scan with `--format table` and no `--output` for each target whose SARIF file holds a finding or whose SARIF scan did not finish, also a report-only target, and SHALL keep the SARIF file.

#### Scenario: A failed gate scan prints a table
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with a fake docker whose scan of the gate target `beta-app` finds a defect
- **THEN** the docker log shows a Trivy image invocation for `beta-app` with `--format table` and no `--output`, and the output of the step holds the table line that the fake docker prints

#### Scenario: A failed gate scan keeps its artifacts
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with a fake docker whose scan of the gate target `beta-app` finds a defect
- **THEN** the SARIF file of `beta-app` has the id `trivy-image-beta-app/` and the status file of `beta-app` holds `1`

#### Scenario: A report-only target with findings prints a table
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with the report-only target `alpha` and a fake docker whose scan of `alpha` finds a defect
- **THEN** the docker log shows a `--format table` invocation for `alpha` and the step exits 0

### Requirement: Per-target Trivy cache
The scan step of `scripts/image-check.sh` SHALL give each target its own Trivy cache directory, mount that directory at `/cache` in the Trivy container, and set `TRIVY_CACHE_DIR` to `/cache` for every Trivy invocation of the target.

#### Scenario: Two targets scan in parallel
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each call
- **THEN** the docker log shows two different host cache directories mounted at `/cache`, one for the scan of `alpha` and one for the scan of `beta-app`, and `TRIVY_CACHE_DIR=/cache` on each Trivy scan

### Requirement: One shared database download
The scan step SHALL get one valid Trivy vulnerability database in a shared cache directory, from the copy in `TRIVY_DB_DIR` or with at most one download, and SHALL link the database into each target cache before the scan of that target starts.

#### Scenario: Shared database copy
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that writes the database files in the shared cache on `--download-db-only`
- **THEN** the docker log holds one `--download-db-only` invocation, and the cache directory of each target holds `db/trivy.db` and `db/metadata.json` before its scan starts

#### Scenario: A valid copy
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with valid copies in `TRIVY_DB_DIR` and a registry that does not answer
- **THEN** the step exits 0 with no download, each target reads the copies, and the output names the `NextUpdate` of the database

### Requirement: Slow parallel scans complete
The scan step SHALL complete a scan of two or more targets without a Trivy cache lock error when each scan takes more than 5 seconds.

#### Scenario: Slow scans on two fixture targets
- **WHEN** `tests/test-image-check.sh` runs the step `scan` on the targets `alpha` and `beta-app` of `tests/fixtures/image/` with a fake docker that holds a cache lock per cache directory and sleeps 6 seconds for each scan
- **THEN** the step exits 0, both status files hold 0, both SARIF files exist, and the step output holds no cache lock error

### Requirement: Gate passes after parallel scans
The gate step SHALL exit 0 and report no failed scan when every target of a parallel scan wrote exit code 0, including a target in `REPORT_ONLY_TARGETS`.

#### Scenario: Gate after two successful scans
- **WHEN** `tests/test-image-check.sh` runs the step `gate` after the slow two-target scan with `REPORT_ONLY_TARGETS=alpha` and exit code 0 for each target
- **THEN** the step exits 0 and its output holds no line that starts with `::error::`

### Requirement: Selectable gate severity
`.github/workflows/image.yml` SHALL take the string input `gate-severity` with the default `HIGH,CRITICAL` and give it to the script as `GATE_SEVERITY`. The scan step SHALL fail on a value other than `HIGH,CRITICAL` or `CRITICAL`. The gate of a target SHALL fail on a finding of one of these severities only. The SARIF file and the findings table SHALL hold the HIGH and CRITICAL findings for each value.

#### Scenario: A value that the report does not cover
- **WHEN** `tests/test-image-check.sh` runs `scan` with `GATE_SEVERITY` of `MEDIUM,HIGH,CRITICAL`, `HIGH` or `CRITCAL`
- **THEN** the step `scan` exits with a failure and its message names the value

#### Scenario: The default fails on a HIGH finding
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with no `GATE_SEVERITY` and a gate target with a HIGH finding
- **THEN** the step `gate` exits with a failure

#### Scenario: A HIGH finding passes a CRITICAL gate
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with `GATE_SEVERITY=CRITICAL` and gate targets with HIGH findings only
- **THEN** the step `gate` exits 0, and each SARIF file and the step output of `scan` hold the finding

#### Scenario: A CRITICAL finding fails a CRITICAL gate
- **WHEN** `tests/test-image-check.sh` runs `scan` and `gate` with `GATE_SEVERITY=CRITICAL` and a gate target with a CRITICAL finding
- **THEN** the step `gate` exits with a failure and its message names that target only

### Requirement: Builder of the image store
The script `scripts/image-check.sh` SHALL select the Buildx driver `docker` when the Docker Engine uses the containerd image store, and `docker-container` for another image store, and `.github/workflows/image.yml` SHALL give that driver to `docker/setup-buildx-action` before the build, and the `name` output of that step to the input `builder` of `docker/bake-action`. The step SHALL fail when the engine does not answer.

#### Scenario: The containerd image store
- **WHEN** `tests/test-image-check.sh` runs the step `driver` with a fake docker whose `info` shows `io.containerd.snapshotter.v1`
- **THEN** the step exits 0 and prints the line `driver=docker`

#### Scenario: The graph driver store
- **WHEN** `tests/test-image-check.sh` runs the step `driver` with a fake docker whose `info` shows no containerd snapshotter
- **THEN** the step exits 0 and prints the line `driver=docker-container`

#### Scenario: An engine that does not answer
- **WHEN** `tests/test-image-check.sh` runs the step `driver` with a fake docker whose `info` exits 1
- **THEN** the step exits with a failure

#### Scenario: No tar copy on the hosted runner
- **WHEN** `image-caller.yml` runs on a pull request that changes `.github/workflows/image.yml`
- **THEN** the live read of the log of the job `Image / Image` shows the Buildx driver `docker`, a `docker buildx bake` command with `--builder default` and no line that holds `sending tarball`

### Requirement: An old database decides no scan
The scan step SHALL let Trivy judge the age of a copy before it passes `--skip-db-update`. It SHALL fail and scan no target when the copy is old or missing and no registry answers.

#### Scenario: An old copy
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with an old copy and a registry that answers
- **THEN** the docker log shows one download, and each target reads the new database

#### Scenario: An old copy and no registry
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with an old copy, and with no copy, and a registry that does not answer
- **THEN** the step exits with a failure, the docker log shows no scan, and the step `gate` exits with a failure

#### Scenario: An old copy of the Java database
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with an old copy of the Java database and a registry that does not answer
- **THEN** no target cache holds that copy, so a scan that needs it downloads it or fails
