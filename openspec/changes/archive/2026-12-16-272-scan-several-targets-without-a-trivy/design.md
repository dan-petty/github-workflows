# Design

## Context

See proposal.md - Why. `scripts/image-check.sh` runs one `scan_one` in the background for each target (`scripts/image-check.sh:174`) and waits for all (`scripts/image-check.sh:177`). The helper `trivy()` mounts one host directory `$state_dir/trivy-cache` at `/cache` and sets `TRIVY_CACHE_DIR=/cache` (`scripts/image-check.sh:133`). `step_scan` downloads the database once into that directory (`scripts/image-check.sh:172`) and starts the scans; each `scan_one` runs the SARIF scan and, on a nonzero code, the table scan through the same helper (`scripts/image-check.sh:151,160`). Trivy 0.77.0 uses a file cache with one lock, so the second container waits 5 seconds and stops with a cache lock error. `tests/test-image-check.sh` drives the script with a fake docker that logs each call and needs no Docker daemon or network.

## Goals / Non-Goals

**Goals:**

- Keep the scans of several targets parallel.
- Download the vulnerability database once per scan step.
- Give each target its own Trivy cache directory so parallel scans take no shared file lock.
- Prove the behavior offline with a fake docker whose two scans take more than 5 seconds and simulate the lock.
- Keep the workflow inputs, SARIF ids, status files, flags and gate behavior unchanged.

**Non-Goals:**

- No new workflow input and no change to `.github/workflows/image.yml`.
- No change to the Trivy version, the severity list, the scanners, the ignore file or the findings table.
- No shared cache backend such as Redis.

## Decisions

- **Give each target its own host cache directory and mount it at `/cache`.** The shared download cache stays at `$state_dir/trivy-cache`. Each target cache is `$state_dir/trivy-caches/<target>`. A separate parent folder keeps a target named `db` or `trivy-cache` from colliding with the shared database files or the shared cache. `trivy()` takes the host cache directory as its first argument, mounts `"$1:/cache"` and keeps `-e TRIVY_CACHE_DIR=/cache`; `scan_one` passes the target cache to both the SARIF scan and the table scan. Each container therefore sets `TRIVY_CACHE_DIR` to its own mounted `/cache` directory.
- **Download once into the shared cache, then copy its `db` directory into each target cache before the target scan starts.** `trivy image --config /dev/null --download-db-only --cache-dir /tmp/trivycachetest` with Trivy 0.77.0 wrote only `db/trivy.db` and `db/metadata.json`. `step_scan` removes `$state_dir/trivy-cache` and `$state_dir/trivy-caches` with the old SARIF and status folders, creates the shared and per-target folders, runs the one download with the shared cache, and in the `tagged` loop copies `"$state_dir/trivy-cache/db"` into `"$state_dir/trivy-caches/$target/"` before starting `scan_one "$target" "$tag" &`. The copy uses the whole `db` directory, so a later Trivy version that adds a database file keeps working. The scans keep `--skip-db-update`, so Trivy reads the copied database and writes no update into the shared cache.
- **Keep the parallel loop and the gate.** The step still starts one `scan_one` per target in the background and waits for all. `scan_one` still writes the status file before the table scan and never fails the scan step; `step_gate` still fails the job for a nonzero or missing status. No workflow change is needed.
- **Extend the fake docker of `tests/test-image-check.sh` with a slow lock case on the fixture targets.** The fake reads `-v <host>:/cache`, writes `db/trivy.db` and `db/metadata.json` into the shared host cache on `--download-db-only`, checks that the target cache holds those files on a scan, and, when a new environment variable enables the slow mode, takes an atomic lock in the host cache directory (`mkdir`), sleeps 6 seconds, writes the SARIF file and removes the lock. If the lock is already held, it sleeps 5 seconds, writes no SARIF file and exits 1, as Trivy does on a cache lock error. A new case runs the steps `tags`, `scan` and `gate` on `tests/fixtures/image/docker-bake.hcl` with `TARGETS` set to `alpha` and `beta-app` and `REPORT_ONLY_TARGETS=alpha`, from the repository root with a temporary `STATE_DIR`. The old shared cache makes one scan fail; the per-target caches let both pass. The case adds about 6 seconds to the test.
- **Document the cache layout in `README.md` and the script header.** The `image.yml` section and the `scan` step comment name the shared download and the per-target cache, so a reader knows why `STATE_DIR` holds both directories.

## Rejected alternatives

- **Run the scans one after the other.** The issue allows it, but it removes the parallel scans that `README.md` and `openspec/specs/shared-workflow-image/spec.md` state (`Scan ... at the same time`) and makes the scan step take the sum of all scan times. The chosen design keeps the parallel behavior and removes the shared lock.
- **Use a cache backend that takes no file lock, such as Redis.** `trivy image --help` lists `--cache-backend` with a Redis URL, but the workflow has no cache service and adding one adds setup, credentials and a failure point for a job that scans a few local images. The file cache with one directory per target needs no service.
- **Download the database once for each target.** `trivy image --help` shows `--download-db-only`; the local download of Trivy 0.77.0 was about 149 MiB. Downloading it for each target multiplies the network transfer and time by the number of targets. One shared download and a local copy avoids the extra downloads.
- **Copy individual database files instead of the `db` directory.** The observed Trivy 0.77.0 cache holds `db/trivy.db` and `db/metadata.json`, but a later version could add a file to `db`. Copying the directory is no more code and keeps a version bump working.
- **Put the per-target caches inside `$state_dir/trivy-cache`.** A target name may be any of `[A-Za-z0-9][A-Za-z0-9_-]*`, including `db`, so a target cache at `$state_dir/trivy-cache/db` would collide with the shared database folder. A sibling folder `$state_dir/trivy-caches` avoids the collision without changing the target-name rule.
- **Run the scan steps in a matrix job or one workflow step per target.** The step list of a reusable workflow is fixed and the design of `image.yml` keeps one job for all targets of a call, so a caller keeps one build graph and one runner. The fix belongs in the script.
- **Use a hard link or symlink from the target cache to the shared database.** Trivy creates lock files in its cache directory and may open the database in place; a shared inode or directory could still take the same lock. A copy gives each container an independent directory.

## Risks / Trade-offs

- **Each target cache holds a copy of the vulnerability database (about 149 MiB for Trivy 0.77.0).** → The number of targets of one call is small, the scan step has `scan-timeout-minutes` (10 minutes by default) and `step_scan` removes the old cache folders at the start of each run. A caller with many targets uses more runner disk, which the runner provides.
- **The copy adds a little time before the scans start.** → The loop copies one `db` directory per target before it starts that target's scan; the copies are local and small compared with the scans, and the parallel scans still overlap.
- **A future Trivy version could change the database layout inside the cache.** → The script copies the whole `db` directory, and the fake docker in the test mirrors the observed `db/trivy.db` and `db/metadata.json`; a Trivy image bump updates the fake if the layout changes.
- **The slow test case adds about 6 seconds to `tests/test-image-check.sh`.** → Only the one new case enables the slow mode, and the job `image-script` has a 3-minute step timeout.
- **The live failure of `dan-petty/devops-cli` is not reproducible in this checkout.** → The issue evidence and the local Trivy 0.77.0 cache layout confirm the cause, and the offline test simulates the lock; the live `Image / Image` job remains the end-to-end check.

## Migration Plan

- Merge the change; the next release of this repository carries the script, and a caller gets it by updating its pin. There is no input or data migration.
- Roll back by reverting the commit: the workflow inputs, SARIF ids, status files and gate contract are unchanged.

## Open Questions

None. The design chooses the per-target cache with one shared database download from the three options of the issue.
