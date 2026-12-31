## MODIFIED Requirements

### Requirement: Workflow call interface
`.github/workflows/image.yml` SHALL declare `on: workflow_call` with the inputs `bake-file`, `targets`, `smoke-dockerfile`, `smoke-command`, `report-only-targets`, `gate-severity`, `java-db`, `runs-on`, `timeout-minutes`, `build-timeout-minutes` and `scan-timeout-minutes`, and SHALL run one job for all targets of a call.

#### Scenario: actionlint accepts the new workflow
- **WHEN** an agent runs `actionlint` in the devtools image
- **THEN** actionlint exits with status 0 and reports no error for `.github/workflows/image.yml` and `.github/workflows/image-caller.yml`

### Requirement: One shared database download
The scan step SHALL get one valid Trivy vulnerability database in a shared cache directory, from the copy in `TRIVY_DB_DIR` or with at most one download, and SHALL link the database into each target cache before the scan of that target starts.

#### Scenario: Shared database copy
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that writes the database files in the shared cache on `--download-db-only`
- **THEN** the docker log holds one `--download-db-only` invocation, and the cache directory of each target holds `db/trivy.db` and `db/metadata.json` before its scan starts

#### Scenario: A valid copy
- **WHEN** `tests/test-image-check.sh` runs the step `scan` with valid copies in `TRIVY_DB_DIR` and a registry that does not answer
- **THEN** the step exits 0 with no download, each target reads the copies, and the output names the `NextUpdate` of the database

## ADDED Requirements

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
