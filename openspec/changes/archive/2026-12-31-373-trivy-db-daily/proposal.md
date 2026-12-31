# Proposal: Keep the Trivy databases in the Actions cache

## Why

Each image scan downloads the Trivy databases (#373). In devops-cli, the pull requests from 2026-12-24 to 2026-12-30 downloaded the vulnerability database (150 MiB) 1,828 times and the Java database (976 MiB) 1,185 times. The databases change a few times a day at most, and a registry that does not answer fails the scan.

## What Changes

- Add `.github/workflows/trivy-db.yml` and `scripts/trivy-db.sh` with its test. A caller runs it two times a day on its default branch.
- `image.yml` restores the copies before the scan. A new input `java-db` also restores the Java database.
- `scripts/image-check.sh` gives Trivy the copies. Trivy judges their age.
- `image-caller.yml` calls `trivy-db.yml` before `image.yml`.
- The change fits one pull request.

## Capabilities

### New Capabilities

- `shared-workflow-trivy-db`: the reusable workflow `trivy-db.yml`.

### Modified Capabilities

- `shared-workflow-image`: the scan reads the copies.

## Impact

- No caller must change. A caller with no `trivy-db.yml` gets one download for each job, as before.
- A caller of `trivy-db.yml` grants `actions: write` to a job that runs only the script of this repository.

## Feasibility

- Read with Trivy 0.77.0 on 2026-12-31: a copy with a later `NextUpdate` gives no request. An old copy gives a download. An old copy and no registry give the exit code 1. With `--skip-db-update` an old copy passes with no message, so no step passes that flag before Trivy judged the copy.
- A scan opens the database for reading only, and an update writes a new file, so the target caches can hold links.
- The vulnerability database has 2.0 GB on disk, and the Java database 1.6 GB.

## Existing Tool Considered

- `aquasecurity/trivy-action` keeps the database in the Actions cache by day. A copy of a pull request serves only that pull request, and it has no step that refreshes the copy of the default branch.
- devtools restores a copy by day and saves it on `main` when its image changes.
- This change uses `actions/cache` and Trivy itself. Its cost is one script of about 120 lines with its test, and two runs a day of about 1 minute.
