# Tasks

## 1. Read a colored log and name an unreadable one

Kind: behavior.

- [ ] 1.1 `tests/test-rerun-transient.sh`: the stub `gh` writes the refusal of `gh` on standard error and
      exits 1 when the log file holds a byte `0x1B` and the call has no `--allow-escape-sequences`; add
      the case of a temporary cause in a log with colors, and the case of a failed log request with a
      message of `gh`, which checks that the output holds the job name and the message and that the
      stub records no request that writes. Keep the case of a job with no log, which the stub answers
      with no message.
  - Verification: `$ tests/test-rerun-transient.sh` fails on the colored case and on the unreadable case
    before task 1.2, and the other cases stay as they are
- [ ] 1.2 `scripts/rerun-transient.sh`: pass `--allow-escape-sequences` on the request for the log of each
      job; keep the standard error of that request in a variable. A non-empty standard error prints the
      name of the job and the message and leaves the run, and an empty one keeps the annotation of the
      job as its cause.
  - Verification: `$ tests/test-rerun-transient.sh && shellcheck scripts/rerun-transient.sh`

## 2. Recognize a missing registry blob and wait for it

Kind: behavior.

- [ ] 2.1 `tests/test-rerun-transient.sh`: a `--classify` case for `BLOB_UNKNOWN: blob unknown to
      registry` with `##[error]Process completed with exit code 1.`; a stub `sleep` on `PATH` that
      appends `sleep <seconds>` to `$GH_STUB/calls`; a case with a registry cause and no
      `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS`, which checks one `sleep 300` before the request to
      `rerun-failed-jobs`; a case with a registry cause and `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=0`;
      and the check that the case of the schema download records no `sleep` in its calls.
  - Verification: `$ tests/test-rerun-transient.sh` fails on each new case before task 2.2
- [ ] 2.2 `scripts/rerun-transient.sh`: add `BLOB_UNKNOWN: blob unknown to registry` to the cause
      `a container registry did not answer`; note when a failed job has that cause, wait 300 seconds, or
      the value of `RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` when it is set, after the loop over the failed
      jobs and before the request to `rerun-failed-jobs`, and only with `--apply`. A value that is not a
      number of seconds waits 0 seconds.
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
      overrides it, and that a log the script cannot read leaves the run as it is with the name of the
      job and the reason in the output.
  - Verification: `$ grep -n 'BLOB_UNKNOWN' README.md` and `$ grep -n 'RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS' README.md`

## 5. Pending after the merge

- Pending an agent: read the job log of the first `Rerun transient` run after the release that waited or
  left a run, with the job name and the reason or the wait it names:
  `devops gh run list --workflow "Rerun transient" --limit 10`
