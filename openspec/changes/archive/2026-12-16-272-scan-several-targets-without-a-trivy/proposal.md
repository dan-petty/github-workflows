# Proposal

## Why

Issue #272 reports that `scripts/image-check.sh` fails the scan of each call with two or more targets: every background `scan_one` mounts the same `$state_dir/trivy-cache` as `/cache`, and Trivy's file cache takes one lock, so the second scan stops after 5 seconds with a cache lock error and writes no SARIF file. The gate then fails the job, also for a target of `report-only-targets`. The fix unblocks `dan-petty/devops-cli#7330`, whose job `Runner Image` builds and scans `runner` and `mcp-server` in one call.

## What Changes

- In `scripts/image-check.sh`, download the Trivy vulnerability database once into a shared cache directory `STATE_DIR/trivy-cache`, copy its `db` directory into one cache directory per target under `STATE_DIR/trivy-caches/<target>`, and mount that target cache at `/cache` with `TRIVY_CACHE_DIR=/cache` for each Trivy invocation of the target (SARIF scan and table scan). Keep the scans parallel.
- Change `trivy()` to take the host cache directory as its first argument instead of hardcoding the shared cache mount, and keep `--config /dev/null`, `--download-db-only`, `--skip-db-update`, `--image-src docker`, `--scanners vuln`, `--ignore-unfixed`, the severity, ignore file, exit codes, SARIF ids, status files, table scan and gate unchanged.
- Extend `tests/test-image-check.sh` with a fake-docker case on the two targets of `tests/fixtures/image/` whose scans take more than 5 seconds and simulate the Trivy cache lock, and assert the shared download, the distinct per-target cache mounts, the copied database files and a passing gate.
- Update the `image.yml` section of `README.md` and the header comment of `scripts/image-check.sh` to describe the shared download and the per-target cache.
- Change no workflow input and no caller contract, so the change is not breaking and the `image.yml` input table stays.
- The change alters behavior that a consumer observes (the scan step completes for several targets), so it carries a spec delta for `shared-workflow-image` and does not set `skip_specs`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-image`: add requirements for a per-target Trivy cache, one shared database download with a copy into each target cache, completion of slow parallel scans, and the gate after parallel scans. The existing requirements, including the SARIF upload, the gate, the flags and the findings table, stay.

## Impact

- `scripts/image-check.sh`
- `tests/test-image-check.sh`
- `README.md`

## Dependencies

None.

## Feasibility

Confirmed on 2026-12-16 against Trivy 0.77.0 and the checkout at a816063.
- `trivy --version` prints `Version: 0.77.0`, the version of `TRIVY_IMAGE` in `.github/workflows/image.yml:106` (`ghcr.io/aquasecurity/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36`). `trivy image --help` lists `--cache-dir`, `--cache-backend` (default `fs`), `--download-db-only` and `--skip-db-update`, so a per-target cache directory and one shared download use existing flags.
- `scripts/image-check.sh:128-136` defines `trivy()` with `-v "$state_dir/trivy-cache:/cache" -e TRIVY_CACHE_DIR=/cache`, `scripts/image-check.sh:164-178` starts one `scan_one ... &` for each target and waits for all, and `scripts/image-check.sh:172` downloads the database once into that shared cache. `scan_one` runs the table scan at line 160 through the same `trivy()`, so the table run shares the lock too.
- `trivy image --config /dev/null --download-db-only --cache-dir /tmp/trivycachetest` with Trivy 0.77.0 downloaded the database and wrote only `db/metadata.json` and `db/trivy.db` under the cache directory. Copying the `db` directory from the shared cache therefore gives each target a complete database before a `--skip-db-update` scan.
- The Trivy troubleshooting page named by the issue (`https://trivy.dev/docs/v0.77/guide/references/troubleshooting#database-and-cache-lock-errors`) documents separate cache directories as a solution to the database and cache lock error; the local Trivy help confirms the cache backend default `fs` uses a directory cache.
- `tests/test-image-check.sh` runs `scripts/image-check.sh` with a fake `docker` on `PATH` and no Docker daemon or network, and `tests/fixtures/image/docker-bake.hcl` holds the two targets `alpha` and `beta-app` that `.github/workflows/image-caller.yml` scans. The existing fake does not simulate the cache lock or a scan longer than 5 seconds, so the plan adds a case for it.
- The live runs and pull requests of `dan-petty/devops-cli` cited in the issue are not in this checkout; the plan confirms the script fault and the cache layout locally and leaves the live run to the `Image / Image` job after merge.

## Existing Tool Considered

The alternatives block of #272 records the verdict in-use for Trivy (Apache-2.0, maintained, `https://deps.dev/go/github.com%2Faquasecurity%2Ftrivy`) and names separate cache directories with one shared database download as a documented solution. The change keeps Trivy and builds no tool. It deletes no internal file or test: it changes the cache-directory argument of `trivy()` and the cache setup of `step_scan`, and keeps the existing flags, SARIF and gate code.
