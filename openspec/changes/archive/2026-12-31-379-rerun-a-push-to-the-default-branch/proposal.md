# Start the failed jobs of a push to the default branch again

## Why

`scripts/rerun-transient.sh` leaves each run that is not of a pull request. A temporary fault, such as a
registry that did not answer, then keeps the default branch red until a person or an agent starts the
failed jobs again (#379).

## What Changes

- The script also accepts the first attempt of a run of a push to the default branch, when the run is of
  the newest commit of that branch. The rules for the causes do not change.
- A push has no pull request, so the script writes no comment for it. The summary of the job names each
  job and its cause.
- After the wait for a registry, the script checks the newest commit of the default branch again.
- `rerun-transient-caller.yml` takes the runs of a push to the default branch. The condition of each other
  caller stays as it is, so nothing changes for another repository until its caller takes these runs.

## Capabilities

### Modified Capabilities

- `shared-workflow-rerun-transient`: the runs that can get a new attempt.

## Impact

- `scripts/rerun-transient.sh` and `tests/test-rerun-transient.sh`
- `.github/workflows/rerun-transient.yml` (comments) and `.github/workflows/rerun-transient-caller.yml`
- `README.md`
