# Design

## Context
The title check is one short job that only reads: the labels file, the title and the commits of the pull request. It writes nothing.

## Decisions
**The workflow and its callers set no concurrency group.** A group protects a resource that two runs share, or saves the time of a run that is out of date. This job shares nothing, and a run takes seconds.

Rejected alternatives:
- `cancel-in-progress: false` with the same group: GitHub still cancels a pending run that a newer run replaces (GitHub docs, "Control the concurrency of workflows and jobs").
- `queue: max` with the same group, which cancels no pending run up to its limit: actionlint 1.7.12 of `mise.lock` refuses it with `unexpected key "queue" for "concurrency" section`, so the checks `actionlint` and `Workflows / Lint` fail. The group also guards nothing, and each run waits for the run before it.
- A group with the head commit in its name: two events of one head commit are in one group, so the group still cancels one of their runs.
- A test that reads the workflow for a `concurrency` key: `openspec/config.yaml` does not take a test that reads a value of a workflow as proof.

## Risks
- Two runs of one head commit both report. Each run reads the current title when its title step runs, and that step is the last of the job.
- A run that failed on a bad title stays on the head commit as `failure`. A group did not remove a completed run either.
