# Design

## Decisions

- **Add `permission-workflows: write` to the App token step of `release.yml`, and let a person grant the Workflows permission to the release App.**: The create-release endpoint needs the workflows permission when the tagged commit differs from main in a workflow file, and the App token step asks for three permissions only.
- **Add no concurrency group and no retry job.**: Both workflows already serialize the runs, and a retry repeats the same permission error.
- **Check the group with a manual process of the mise commands, not a `devops` command.**: The repository has no `devops` program. The README names the mise commands as the checks of the job Workflows / Lint.

## Rejected alternatives

- **Add a retry job for a failed Release run.**: The file .github/workflows/release.yml sets `cancel-in-progress: false`, so the runs are already serial. A retry repeats the same permission error because the cause stays.
- **Order the two merges by process.**: A later workflow change breaks the order again. The order does not give the token the missing permission: `.github/workflows/release.yml:127: permission-pull-requests: write` is the last grant.
- **Verify with `uv run devops ci --check --only actionlint,zizmor`.**: The search for `mise exec -- actionlint` shows `README.md:413` with the mise commands, and no file of the repository holds a `devops` program.

## Security

The token of the release App gets one more repository permission, workflows write, so it can create a tag of a commit that changes a workflow file. A person must grant Workflows read and write to the release App in its settings, and confirm that only the environment release holds its key. The checks `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/workflows/` fail when the step asks for an unknown permission input.
