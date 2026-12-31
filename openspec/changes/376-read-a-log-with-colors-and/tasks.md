# Tasks

## 1. Read a colored log and name an unreadable one

Kind: behavior.

- [ ] 1.1 `tests/test-rerun-transient.sh`: the stub `gh` writes the refusal of `gh` on standard error and
      exits 1 when the log file holds a byte `0x1B` and the call has no `--allow-escape-sequences`; the
      stub writes `gh: HTTP 404` on standard error and exits 1 when the job has no log file; a file
      `$GH_STUB/<id>.logerror` makes the stub write its text on standard error and exit 1; add the case
      of a temporary cause in a log with colors, the case of a log request that fails with the message
      `gh: HTTP 500` (the output holds the job name and the message, and the stub records no request
      that writes), and the case of a log request that fails with `gh: HTTP 410` and an annotation that
      shows a temporary cause (the stub records the request to `rerun-failed-jobs`). The existing cases
      of a job with no log keep their annotation, and now prove the rule of `HTTP 404`.
  - Verification: `$ tests/test-rerun-transient.sh` fails on the colored case and on the unreadable case
    before task 1.2, and the other cases stay as they are
- [ ] 1.2 `scripts/rerun-transient.sh`: pass `--allow-escape-sequences` on the request for the log of each
      job; keep the exit status and the standard error of that request. A failed request whose standard
      error holds `HTTP 404` or `HTTP 410` keeps the annotation of the job as its cause, as today. A
      failed request with another message prints the name of the job and the message and leaves the run.
  - Verification: `$ tests/test-rerun-transient.sh && shellcheck scripts/rerun-transient.sh`

## 2. Recognize a missing registry blob and wait for it

Kind: behavior.

- [ ] 2.1 `tests/test-rerun-transient.sh`: a `--classify` case for `BLOB_UNKNOWN: blob unknown to
      registry` with `##[error]Process completed with exit code 1.`; a stub `sleep` on `PATH` that
      appends `sleep <seconds>` to `$GH_STUB/calls`; a stub that counts the reads of the pull request in
      `$GH_STUB/pull-reads` and answers the second read from `$GH_STUB/pull.2` when that file exists;
      a case with a registry cause and no `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS`, which checks
      one `sleep 300` before the request to `rerun-failed-jobs`; a case with a registry cause and
      `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=0`; a case with a registry cause and
      `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=5m`, which checks that the output holds the name of the
      variable and `5m`, and that the stub records no `sleep` and no request that writes; a case with a
      registry cause whose second read of the pull request holds a newer commit, which checks one
      `sleep` and no request that writes; and the check that the case of the schema download records no
      `sleep` in its calls.
  - Verification: `$ tests/test-rerun-transient.sh` fails on each new case before task 2.2
- [ ] 2.2 `scripts/rerun-transient.sh`: add `BLOB_UNKNOWN: blob unknown to registry` to the cause
      `a container registry did not answer`; note when a failed job has that cause, wait 300 seconds, or
      the value of `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` when it is set, after the loop over the failed
      jobs and before the request to `rerun-failed-jobs`, and only with `--apply`. A value that is not a
      whole number of seconds prints the name of the variable and the value and leaves the run. After
      the wait and before the request that writes, check again that the pull request is open and that
      the run belongs to its newest commit, and leave the run when that check fails.
  - Verification: `$ tests/test-rerun-transient.sh && shellcheck scripts/rerun-transient.sh`

## 3. Give the job room for the wait

Kind: workflows.

- [ ] 3.1 `.github/workflows/rerun-transient.yml`: set `timeout-minutes: 10` on the job and
      `timeout-minutes: 8` on the step `Run the failed jobs again when the cause is temporary`.
  - Verification: `$ actionlint && zizmor --offline .github/ && yamllint --strict .github`

## 4. Document the cause and the wait

Kind: documents.

- [ ] 4.1 `README.md`, section `### rerun-transient.yml`: name the layer that a registry does not serve as
      a temporary cause, and state the wait of 5 minutes after a registry fault, the variable that
      overrides it, that a value of it that is not a number of seconds leaves the run with an error,
      that the script checks the pull request and its head commit again after the wait, and that a job
      whose log request fails with another message than `HTTP 404` or `HTTP 410` leaves the run as it is
      with the name of the job and the reason in the output.
  - Verification: `$ grep -n 'BLOB_UNKNOWN' README.md` and `$ grep -n 'RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS' README.md`

## 5. Pending after the merge

- Pending an agent: read the job log of the first `Rerun transient` run after the release that waited or
  left a run, with the job name and the reason or the wait it names:
  `devops gh run list --workflow "Rerun transient" --limit 10`
