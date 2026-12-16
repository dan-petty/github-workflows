# Tasks

## 1. Prove the Trivy flags and the findings table with the script test

Kind: behavior. Reads: `tests/test-image-check.sh`, `scripts/image-check.sh`. Changes: `tests/test-image-check.sh`.

- [x] 1.1 Extend the fake `docker` of `tests/test-image-check.sh` to read `--format` and, when it gets `--format table`, print `TABLE <tag>` to stdout. In the existing scan case at line 180 (`TARGETS=$'alpha\nbeta-app'`, `REPORT_ONLY_TARGETS=alpha`, `FAKE_TRIVY_FAIL='alpha beta-app'`), add assertions that the docker log holds `--config /dev/null` on the `--download-db-only` line, on the SARIF scan of each target and on the table scan of `beta-app`; that it holds `--scanners vuln` and `--ignore-unfixed` on each target scan; that it holds one `--format table` line, for `beta-app`, with no `--output`; that it holds no `--format table` line for `alpha`; that the step output holds `TABLE example.com/test/beta-app:ci`; that the status file of `alpha` holds `0` and the status file of `beta-app` holds `1`; and that each SARIF id stays `trivy-image-<target>/`. Run the test; the new assertions fail because the script holds none of the flags and no table run. Change no other case.
  - Verification: `$ tests/test-image-check.sh` exits nonzero and its output holds a line that starts `FAIL scan:` for each new assertion and no other `FAIL` line

## 2. Pass the Trivy flags and print the table

Kind: behavior. Reads: `scripts/image-check.sh`. Changes: `scripts/image-check.sh`.

- [x] 2.1 In `scripts/image-check.sh`, change the `trivy image --download-db-only` line of `step_scan` to `trivy image --config /dev/null --download-db-only`. In `scan_one`, replace the one SARIF invocation with an array `scan` of the common arguments `image`, `--skip-db-update`, `--image-src docker`, `--config /dev/null`, `--scanners vuln`, `--ignore-unfixed`, `--severity HIGH,CRITICAL` and `--exit-code "$exit_code"`; append `--ignorefile "/work/$trivy_ignore_file"` when the file exists; run `trivy "${scan[@]}" --format sarif --output "/out/$target.sarif" "$tag"` and keep its code; write the status file; then, when the code is not 0, run `trivy "${scan[@]}" --format table "$tag"` with `|| true` and no `--output`, so the table reaches the job log and the SARIF file and the status stay. Update the header comment of the `scan` step to name `--config /dev/null`, `--scanners vuln`, `--ignore-unfixed` and the table on failure.
  - Verification: `$ tests/test-image-check.sh` exits 0 and its output holds no line that starts `FAIL`
  - Verification: `$ shellcheck scripts/image-check.sh tests/test-image-check.sh` passes

## 3. Document the scan flags and the table

Kind: documents. Reads: `README.md`, `scripts/image-check.sh`. Changes: `README.md`.

- [x] 3.1 In the `image.yml` section of `README.md`, change the `Scan` row of the step table at line 479 and add one paragraph after the table: the scan passes `--config /dev/null` to every Trivy image invocation, so a caller's root `trivy.yaml` cannot change it; it passes `--scanners vuln` and `--ignore-unfixed`, so secret scanning is off and an unfixed finding does not fail the gate; and when a gate scan fails, a second Trivy scan with `--format table` and no output file prints the findings in the job log, while the SARIF file and the exit code stay. Keep the input table and the caller permissions unchanged.
  - Verification: `$ grep -n -- '--scanners vuln' README.md` prints the line of the `image.yml` section
  - Verification: `$ grep -n -- '--config /dev/null' README.md` prints the line of the `image.yml` section
  - Verification: `$ grep -n -- '--ignore-unfixed' README.md` prints the line of the `image.yml` section

## 4. Declare the image scope label

Kind: manifests. Reads: `.github/labels.yml`. Changes: `.github/labels.yml`.

- [x] 4.1 Add the label `scope/image` with color `DCDCD6` and description `The reusable image check workflow` to `.github/labels.yml` after `scope/docs`, so intake can give an issue with the `image` scope its label. Keep the header comment and the `autorelease:` labels unchanged.
  - Verification: `$ yq -e '.[] | select(.name == "scope/image" and .color == "DCDCD6")' .github/labels.yml` exits 0
  - Verification: `$ yamllint --strict .github/labels.yml` passes

## Workflow follow-up

- Pending an agent: after the merge, run `tests/test-image-check.sh` on `main` and post one comment with the last line of its output, which must be `<n> cases, 0 failed`, and the number of lines that start `FAIL`, which must be 0.
- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
