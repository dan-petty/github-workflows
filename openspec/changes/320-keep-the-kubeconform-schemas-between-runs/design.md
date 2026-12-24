# Design

## Context

See `proposal.md` - Why. `check_kubeconform` of `scripts/k8s-validate.sh` runs kubeconform with
`-schema-location default`, the CRDs-catalog location and the yannh location, and no `-cache` option, so
each run downloads each schema. The job `Validate` of `.github/workflows/k8s-validate.yml` runs in the
devtools image and has no cache step.

kubeconform v0.8.0 of the devtools image has the option `-cache <folder>`. It writes each schema that it
downloads to that folder under the SHA-256 of the schema URL, and it stops with an error when the folder
does not exist. A second run with the folder and the network blocked exits 0.

Sample source: `cache="$(mktemp -d)"; printf 'apiVersion: v1\nkind: ConfigMap\nmetadata:\n  name: example\n' > /tmp/cm.yaml; kubeconform -strict -summary -schema-location default -cache "$cache" /tmp/cm.yaml; find "$cache" -type f`

The captured file is `2ec27a5ad3d09b3054fe3346ced4951ca6f9ad43afc2015f8113b465033a5d3f`, the SHA-256 of
`https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/master-standalone-strict/configmap-v1.json`.
The offline case of `tests/test-k8s-validate.sh` that seeds a full cache uses this layout.

## Goals / Non-Goals

**Goals:**
- Keep downloaded schemas between runs of `k8s-validate.yml`, so a run downloads only the schemas that
  the cache does not hold.
- Limit the age of the cache, because the CRD schemas come from the `main` branch of the catalog.
- Keep the failure of a resource with no schema.

**Non-Goals:**
- Cache the Helm chart downloads or the Kustomize render (`k8s-validate.yml` keeps the three render
  attempts, which another change owns).
- Change a workflow input or a template question.
- Cache schemas across repositories: `actions/cache` keeps each repository's cache in its own scope.

## Decisions

- **Give the folder to kubeconform with `-cache` in `check_kubeconform`, and read the folder from
  `KUBECONFORM_CACHE`.**: The folder is `KUBECONFORM_CACHE` when set, and `$work/kubeconform-cache` when
  empty, so a local run with no variable uses a folder that the script removes on exit. The step creates
  the folder with `mkdir -p` before it runs kubeconform, because kubeconform v0.8.0 fails when the folder
  does not exist.
- **Give the workflow the folder `/tmp/kubeconform-cache`.** The folder is outside the caller workspace,
  so the job leaves no cache file in the repository and the path is the same in a container job and with
  `container: false`. The job sets `KUBECONFORM_CACHE` in its `env`, and the `actions/cache` step uses
  `${{ env.KUBECONFORM_CACHE }}` as its path, so one value names the folder for both.
- **Restore and save with `actions/cache` at the commit of release tag `v4.3.0`.** The workflow pins the
  action at `0057852bfaa89a56745cba8c7296529d2fc39830` with `# v4.3.0`, as AGENTS.md rule 6 requires,
  and the `github-actions` manager of Renovate updates the pin with the `fix(deps)` prefix of this
  repository.
- **Put the ISO week in the cache key, with a restore-key prefix.** A step runs
  `printf 'week=%s\n' "$(date -u +%G-W%V)" >> "$GITHUB_OUTPUT"` with the id
  `kubeconform-cache-week`. The key is
  `kubeconform-${{ runner.os }}-${{ steps.kubeconform-cache-week.outputs.week }}`, and `restore-keys` is
  `kubeconform-${{ runner.os }}-`. A run whose week has no cache restores the latest cache of an earlier
  week through the prefix and saves a new cache under the key of its week, so the schemas of the
  `main` branch of the catalog refresh each week while a run still starts from the last cache.
- **Run the cache step before `Run kubeconform` and after the render step.** A failed render then stops
  the job before it reads or writes the cache.
- **Test the cache offline with the SHA-256 of the schema URL and a proxy that refuses connections.**
  The case writes the schema of `ConfigMap` into the cache folder under the name that kubeconform v0.8.0
  reads, then runs the step with `HTTPS_PROXY=http://127.0.0.1:1` and `HTTP_PROXY=http://127.0.0.1:1`.
  The case for a missing schema runs a `Widget` of `example.com/v1` with an empty cache and the same
  proxy. The cases for the option itself put a fake kubeconform on `PATH` that prints its arguments, so
  they assert the `-cache` path and the default folder with no network.
- **Keep `kubeconform` in the cache key prefix without a content hash of the caller.** The resources of
  each caller change, so a hash of the caller files would make a new cache key for each change and give
  no reuse. The week token is the age limit that the issue asks for.
- **State the behavior in `README.md` and in the header comments.** The section `k8s-validate.yml` of
  `README.md`, the header of `scripts/k8s-validate.sh` (input `KUBECONFORM_CACHE`), the header comment of
  `.github/workflows/k8s-validate.yml` and the case list of `tests/test-k8s-validate.sh` name the cache
  folder, the weekly key and the restore-key prefix.

## Rejected alternatives

- **Retry the schema downloads more times in the step.**: The issue rejects this: each retry makes the
  step slower, and a longer refusal still fails the step. kubeconform already tries each download three
  times, as its message `giving up after 3 attempt(s)` shows.
- **Pass `-ignore-missing-schemas` to kubeconform.**: `kubeconform -h` lists this option, and it skips a
  resource with no schema instead of failing. The issue rejects it because it hides a resource with no
  schema, and the requirement that a resource with no schema fails depends on its absence.
- **Use a cache key with no age token.** The schemas of the CRDs-catalog come from its `main` branch
  (`scripts/k8s-validate.sh:56`), so a fixed key would keep a stale CRD schema without limit. The issue
  asks for an age limit through the key.
- **Use a key for each run (`github.run_id`).** A new key for each run saves a new cache on each run,
  gives no age limit and pushes the older entries out of the cache quota. The weekly key reuses one cache
  for the week and replaces it each week.
- **Pin `actions/cache` at `main` or by a bare tag.** AGENTS.md rule 6 requires the commit of a release
  tag with the tag in a comment, and a ruleset can refuse a bare tag.
- **Put the cache folder in the caller workspace.** The cache holds downloaded files of the tool, not
  files of the caller; `/tmp/kubeconform-cache` keeps `git status` of the caller clean and exists in both
  container and host modes.
- **Split the cache into `actions/cache/restore` and `actions/cache/save` steps.** One `actions/cache`
  step restores before the step and saves in its post step after the job, which is the option that the
  issue names and needs one step fewer.

## Risks / Trade-offs

- **A cache that a run saves after a partial render holds only the schemas of that run.** GitHub keeps a
  cache entry for a key that already exists, so the first run of a week decides the entry of that week.
  A later run of the same week downloads a schema that the entry lacks, and it works when the host
  answers; the next week starts from a new key. The alternative of a key for each run was rejected.
- **A pull request writes a cache under its own merge ref, which main does not read.** GitHub scopes a
  cache of a pull request to that pull request, so main restores the cache of main, and a pull request
  restores the most recent cache of main through the restore-key prefix. The job has `contents: read`
  only and passes no secret to the cache step.
- **The cache grows with the kinds of the callers.** One cache holds the schemas of the resources that
  the runs of the repository validate; the weekly key bounds its age, and GitHub removes an entry that
  no run uses.

## Open Questions

None.
