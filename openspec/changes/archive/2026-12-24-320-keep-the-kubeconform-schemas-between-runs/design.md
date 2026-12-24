# Design

## Context

See `proposal.md` - Why. kubeconform asks its schema locations in order and takes the first schema that it finds. It
writes each schema that it downloads to the folder of `-cache`, but it does not write an answer "404 Not Found". The job
`Validate` runs in the devtools image or on the runner, and `/tmp` is one folder for all its steps in both forms.

## Goals / Non-Goals

**Goals:**

- A run with a full cache sends no request to the schema host.
- A run after a refused request downloads only the schemas that are missing.
- No schema of the cache is older than one ISO week.

**Non-Goals:**

- A cache of the Helm chart downloads.
- An input for the folder or for the age limit.

## Decisions

- **Select the URL from the API group in the first schema location.** A resource of `apiextensions.k8s.io` gets the
  non-standalone schema, a resource of another API group of Kubernetes gets the standalone schema, and each other
  resource gets the schema of the CRDs-catalog. The list of the groups is that of `api/discovery/apis.json` of
  kubernetes/kubernetes. The CRDs-catalog has no folder with the name of one of these groups.
- **Keep the default location and the non-standalone location after it.** They find a kind of an API group that a later
  release of Kubernetes adds, before the list has it. Such a kind passes, but each run asks the host for it.
- **Make the folder in the script, before kubeconform starts.** kubeconform stops at a folder that does not exist, so a
  local run needs no `mkdir`.
- **Restore only a cache of the same ISO week.** The key starts with `kubeconform-<year>-W<week>-`, and the restore step
  matches this prefix. Thus the first run of a week downloads the CRD schemas of the branch `main` of the catalog again.
- **End the key with a digest of the names of the schemas.** GitHub never changes a saved cache. With this digest, a run
  that downloaded a schema saves a new cache, and a run that downloaded nothing saves none. Two calls with different
  resources get one cache with the schemas of both after some runs.
- **Save the cache also after a failed step.** The step that failed on one schema downloaded the others, so the next
  attempt needs only the rest.
- **A cache service that fails does not fail the job.** Both cache steps have a limit of 2 minutes and
  `continue-on-error`, because the check needs no cache.
- **Test with a proxy that refuses each connection.** The cases write one schema of each source to the cache, under the
  SHA-256 of its URL, and run the script with `HTTPS_PROXY=http://127.0.0.1:1`.

## Rejected alternatives

- **Only the option `-cache`, with the schema locations as they were.** A second run with a full cache and a blocked
  network failed on `RecurringJob` and `CustomResourceDefinition` (`proposal.md` - Feasibility).
- **The CRDs-catalog as the first location.** Each built-in kind then gets a 404 of the catalog in each run.
- **A restore key that also matches an earlier week.** kubeconform reads each schema that the folder holds and downloads
  it no more, so the job would save the old schemas under the key of the new week. The age would have no limit.
- **One step `actions/cache` with a key of the week.** It saves only after a job that passes, so a second attempt after a
  refused request starts with no schema. The first run of a week also sets the cache of that week, and a schema that it
  did not need is downloaded in each later run.
- **A key for each run (`github.run_id`).** Each run saves a cache, also when it has no new schema.
- **More attempts in the step, or `-ignore-missing-schemas`.** #320 rejects both: a longer refusal still fails the step,
  and the option hides a resource that has no schema.

## Risks / Trade-offs

- The first run of each week still needs the host for each schema. A refused request fails that run, and the next attempt
  downloads the rest.
- A pull request reads the caches of its own branch and of the default branch. A caller that never runs the job on the
  default branch starts each pull request with an empty cache.
- kubeconform finds no standalone schema of the three access reviews of `authorization.k8s.io`, such as
  `SubjectAccessReview`, so each run asks the host for them. They are requests to the API server that it does not store,
  so a manifest of a repository holds none.

## Open Questions

None.
