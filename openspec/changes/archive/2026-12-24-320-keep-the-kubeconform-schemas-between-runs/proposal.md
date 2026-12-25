# Proposal

## Why

The step `Run kubeconform` of `k8s-validate.yml` downloaded each schema from `raw.githubusercontent.com` in each run
(#320). When that host refuses a request for a time, the step fails and a correct pull request cannot merge. On
2026-12-24 a pull request that changed only version numbers failed 2 times in 11 minutes, on the schemas of
`RecurringJob` and `BackupTarget`, two custom resources of `longhorn.io`. The other resources were valid.

## What Changes

- `check_kubeconform` of `scripts/k8s-validate.sh` makes the folder `KUBECONFORM_CACHE` and gives it to kubeconform with
  `-cache`. An empty variable selects a folder in the work folder of the run.
- The script gives kubeconform, as the first schema location, one template that selects the URL of the schema from the
  API group. A run with a full cache then sends no request, also for a custom resource.
- The job `Validate` restores that folder before the step and saves it after the step, with `actions/cache/restore` and
  `actions/cache/save`. The key holds the ISO week, and it ends with a digest of the names of the schemas. A run that
  fails saves the schemas that it downloaded.
- `tests/test-k8s-validate.sh`, `README.md` and the header comments cover the cache.

The change adds no workflow input and no template question, so a caller changes nothing. It fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: the step `kubeconform` reads its schemas from a cache folder, and the job `Validate` keeps
  that folder between runs for one ISO week at most.

## Impact

- `scripts/k8s-validate.sh`
- `.github/workflows/k8s-validate.yml`
- `tests/test-k8s-validate.sh`
- `README.md`
- `actions/cache` v6.1.0, which the `github-actions` manager of Renovate updates

## Feasibility

The premise holds, but the option `-cache` alone does not meet the first acceptance criterion. Each result is of
kubeconform v0.8.0:

- `kubeconform -h` lists `-cache string`, "cache schemas downloaded via HTTP to this folder". The folder holds one file for
  each schema, with the SHA-256 of its URL as the name. A folder that does not exist stops kubeconform.
- A run with the locations `default`, CRDs-catalog and non-standalone, on a `ConfigMap`, a `RecurringJob` and a
  `CustomResourceDefinition`, filled the cache with 4 files. A second run with the network blocked gave
  `Valid: 1, Errors: 2`: kubeconform asked the location `default` for the other two again, because the cache keeps no
  answer "404 Not Found". The two failures of 2026-12-24 were on such custom resources.
- With the template as the first location, a run on 29 kinds of 27 API groups of Kubernetes and of common operators gives
  the same result for each kind as the locations of before. A second run with the network blocked needs no download,
  except for `SubjectAccessReview` ("Risks / Trade-offs" of `design.md`).
- A `Widget` of `example.com/v1` with the network open fails with `could not find schema for Widget`.
- The host refused requests during the work on this change. Three runs with one cache folder had 5, 1 and 0 failed
  downloads.

## Existing Tool Considered

The option `-cache` of kubeconform and the action [actions/cache](https://github.com/actions/cache) (MIT) cover the
need, and the schema location of kubeconform is a Go template that can select the URL. The change adds no tool. The
template replaces the CRDs-catalog location of the script.
