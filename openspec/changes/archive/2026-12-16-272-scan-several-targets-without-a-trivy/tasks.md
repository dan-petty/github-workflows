# Tasks

## 1. Prove per-target caches and slow parallel scans with the script test

Kind: behavior. Reads: `tests/test-image-check.sh`, `scripts/image-check.sh`, `tests/fixtures/image/docker-bake.hcl`. Changes: `tests/test-image-check.sh`.

- [x] 1.1 Extend the fake `docker` of `tests/test-image-check.sh` to read the `-v <host>:/cache` mount and `--download-db-only`, create `db/trivy.db` and `db/metadata.json` in the shared host cache on the download, fail a scan whose host cache lacks those files, and, when `FAKE_TRIVY_SLOW=1`, take an atomic lock in the host cache directory, sleep 6 seconds, write the SARIF file and remove the lock, or on a held lock sleep 5 seconds, write no SARIF file and exit 1. Add a case that runs `tags`, `scan` and `gate` on the fixture `tests/fixtures/image/docker-bake.hcl` with `TARGETS=$'alpha\nbeta-app'`, `REPORT_ONLY_TARGETS=alpha` and `FAKE_TRIVY_SLOW=1`, using a temporary `STATE_DIR`, and asserts: the scan step exits 0; the docker log holds one `--download-db-only`; the two scans mount different host cache directories at `/cache` and both set `TRIVY_CACHE_DIR=/cache`; each target cache holds `db/trivy.db` and `db/metadata.json`; both status files hold 0; both SARIF files have the id `trivy-image-<target>/`; the gate exits 0 and prints no `::error::`; and the step output holds no cache lock error. Keep the existing cases passing.
  - Verification: `$ tests/test-image-check.sh` exits nonzero on the current script and its output holds `FAIL` lines for the distinct cache directories and for the slow two-target scan, with no `FAIL` line from an existing case

## 2. Give each target its own Trivy cache after one shared download

Kind: behavior. Reads: `scripts/image-check.sh`, `tests/test-image-check.sh`. Changes: `scripts/image-check.sh`.

- [x] 2.1 In `scripts/image-check.sh`, change `trivy()` to take the host cache directory as its first argument, mount `"$1:/cache"`, shift the argument, and keep `-e TRIVY_CACHE_DIR=/cache` and the other container options. In `step_scan`, remove and create `$state_dir/trivy-cache` and `$state_dir/trivy-caches` with the SARIF and status folders; run the one `trivy "$state_dir/trivy-cache" image --config /dev/null --download-db-only`; in the `tagged` loop create `$state_dir/trivy-caches/$target`, copy `"$state_dir/trivy-cache/db"` into it before starting `scan_one "$target" "$tag" &`, and wait for all as before. In `scan_one`, pass `"$state_dir/trivy-caches/$target"` to each `trivy` call (SARIF and table). Update the header comment of the `scan` step to name the shared download and the per-target cache.
  - Verification: `$ tests/test-image-check.sh` exits 0 and its output holds no line that starts `FAIL`
  - Verification: `$ shellcheck scripts/image-check.sh tests/test-image-check.sh` passes

## 3. Document the shared download and per-target caches

Kind: documents. Reads: `README.md`, `scripts/image-check.sh`. Changes: `README.md`.

- [x] 3.1 In the `image.yml` section of `README.md`, update the `Scan` row and the paragraph after the table to state that the scan downloads the Trivy database once into `STATE_DIR/trivy-cache`, copies its `db` directory into a per-target cache `STATE_DIR/trivy-caches/<target>`, and mounts each target cache at `/cache` with `TRIVY_CACHE_DIR=/cache`, so parallel scans take no shared cache lock. Keep the input table and the caller permissions unchanged.
  - Verification: `$ grep -n -F 'trivy-caches' README.md` prints the line of the `image.yml` section
  - Verification: `$ grep -n -F 'TRIVY_CACHE_DIR' README.md` prints the line of the `image.yml` section

## 4. Run the checks of the touched files

Kind: other. Reads: `README.md`, `scripts/image-check.sh`, `tests/test-image-check.sh`. Changes: none.

- [x] 4.1 Run the commands of the CI jobs whose files the change touches: the image script test, the shell lint, the workflow lint and the private-data guard, and confirm each passes.
  - Verification: `$ tests/test-image-check.sh` exits 0 with a last line of `<n> cases, 0 failed`
  - Verification: `$ git ls-files -z '*.sh' | xargs -0 -r shellcheck` passes
  - Verification: `$ actionlint` passes
  - Verification: `$ zizmor --offline .github/` passes
  - Verification: `$ git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict` passes
  - Verification: `$ scripts/private-data-scan.sh dir .` passes

## Workflow follow-up

- Pending an agent: after the merge, run `tests/test-image-check.sh` on `main` and post one comment with the last line of its output, which must be `<n> cases, 0 failed`, and the number of lines that start `FAIL`, which must be 0.
- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
