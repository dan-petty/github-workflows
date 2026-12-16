## ADDED Requirements

### Requirement: Per-target Trivy cache
The scan step of `scripts/image-check.sh` SHALL give each target its own Trivy cache directory, mount that directory at `/cache` in the Trivy container, and set `TRIVY_CACHE_DIR` to `/cache` for every Trivy invocation of the target.

#### Scenario: Two targets scan in parallel
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that records each call
- **THEN** the docker log shows two different host cache directories mounted at `/cache`, one for the scan of `alpha` and one for the scan of `beta-app`, and `TRIVY_CACHE_DIR=/cache` on each Trivy scan

### Requirement: One shared database download
The scan step SHALL download the Trivy database once into a shared cache directory and SHALL copy the database into each target cache before the scan of that target starts.

#### Scenario: Shared database copy
- **WHEN** `tests/test-image-check.sh` runs the step `scan` for the targets `alpha` and `beta-app` with a fake docker that writes the database files in the shared cache on `--download-db-only`
- **THEN** the docker log holds one `--download-db-only` invocation, and the cache directory of each target holds `db/trivy.db` and `db/metadata.json` before its scan starts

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
