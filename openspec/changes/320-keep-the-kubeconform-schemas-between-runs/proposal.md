# Proposal

## Why

The step `Run kubeconform` of `k8s-validate.yml` downloads each schema from `raw.githubusercontent.com` on
each run (#320). When that host refuses a request for a time, the step fails and a correct pull request
cannot merge: on 2026-12-24 a pull request that changed only version numbers failed two times in 11
minutes, on the schemas of `RecurringJob` and `BackupTarget`, while the other 110 and 111 resources were
valid. The step keeps no schema between runs.

## What Changes

- `check_kubeconform` of `scripts/k8s-validate.sh` passes the cache folder to kubeconform with `-cache` and
  creates the folder before the run. The folder is `KUBECONFORM_CACHE` when set, and a folder of the
  temporary work folder of the run (`$work/kubeconform-cache`) when the variable is empty.
- `tests/test-k8s-validate.sh` has offline cases for the cache option: a full cache passes with blocked
  network and writes no new schema, a missing schema fails with an empty cache and blocked network, a
  named `KUBECONFORM_CACHE` reaches kubeconform with `-cache`, and an empty variable selects a folder in
  the temporary work folder.
- The job `Validate` of `.github/workflows/k8s-validate.yml` sets `KUBECONFORM_CACHE` to
  `/tmp/kubeconform-cache`, outside the workspace of the caller, and restores and saves that folder with
  `actions/cache`, pinned at the commit of release tag `v4.3.0`. The cache key holds the ISO week of the
  run, and a restore-key prefix restores the cache of the previous week, so the CRD schemas from the
  `main` branch of the catalog refresh each week.
- `README.md` and the header comments of the script, the workflow and the test state the cache behavior.
- The change adds requirements to the capability `shared-workflow-k8s-validate`. It changes no workflow
  input and no template question, so it is no breaking change and needs no action of a caller.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: the step `kubeconform` passes a cache folder to kubeconform, uses a
  folder of the temporary work folder when the variable is empty, needs no download with a full cache,
  and still fails on a resource with no schema; the job `Validate` keeps the cache between runs with an
  ISO-week key and a restore-key prefix.

## Impact

- Code: `scripts/k8s-validate.sh`, `.github/workflows/k8s-validate.yml`
- Tests: `tests/test-k8s-validate.sh`
- Documents: `README.md`
- Dependencies: `actions/cache` v4.3.0 at
  `0057852bfaa89a56745cba8c7296529d2fc39830`, which the `github-actions` manager of Renovate updates
- A run with a full cache downloads no schema. A resource whose schema the cache does not hold still needs
  network access, and fails the step when that schema cannot be downloaded.

## Feasibility

**Premise verdict:** holds

- `kubeconform -v` prints `v0.8.0`, and `kubeconform -h` lists `-cache string` with the text
  `cache schemas downloaded via HTTP to this folder`.
- The premise holds on `origin/main` at `0530ae1`: `scripts/k8s-validate.sh:254` defines
  `check_kubeconform`, and its call `kubeconform -strict -summary -schema-location default ...` has no
  `-cache` option, so each run downloads each schema again. `.github/workflows/k8s-validate.yml:180`
  runs the step `Run kubeconform` with no step that restores or saves a cache.
- A local run of kubeconform v0.8.0 on a ConfigMap manifest with `-cache <folder>` wrote one file, named
  by the SHA-256 of the schema URL
  `https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/master-standalone-strict/configmap-v1.json`.
  A second run of the same manifest with `HTTPS_PROXY=http://127.0.0.1:1` and `HTTP_PROXY=http://127.0.0.1:1`
  exited 0 with `Summary: 1 resource found in 1 file - Valid: 1, Invalid: 0, Errors: 0, Skipped: 0`.
  A run with a cache path that does not exist exited 1 with `failed opening cache folder ... no such
  file or directory`, so the step creates the folder before kubeconform runs.
- A run of kubeconform v0.8.0 on a `Widget` manifest of `example.com/v1` with an empty cache and
  `HTTPS_PROXY=http://127.0.0.1:1` exited 1 with `failed downloading schema at ...`, so a kind whose
  schema the cache does not hold still fails the step with no `-ignore-missing-schemas`.
- `git ls-remote --tags https://github.com/actions/cache.git refs/tags/v4.3.0` gives the commit
  `0057852bfaa89a56745cba8c7296529d2fc39830`, the pin of `actions/cache` with the tag in its comment.
- The tests of the repository run in the devtools image, which holds `bash`, `env`, `mktemp`, `grep`,
  `sha256sum`, `date`, `kubeconform`, `shellcheck`, `actionlint`, `yamllint`, `zizmor` and `pre-commit`.
  The new cases use no network: they seed the cache from the SHA-256 of the schema URL and block the
  schema hosts with an `HTTPS_PROXY` and `HTTP_PROXY` on the loopback address that refuses connections.
- `pre-commit` of the devtools image runs the `check-yaml` hook of `.pre-commit-config.yaml` on the
  workflow file.

## Existing Tool Considered

The alternatives check of 2026-12-24 in the issue body gives verdict `none`: it found no separate tool
and no citable tool source. The change uses the tools that the issue names: the `-cache` option of
kubeconform (BSD-2-Clause, version 0.8.0 of the devtools image) and `actions/cache` (MIT, version
v4.3.0). kubeconform writes each downloaded schema to the cache folder, and `actions/cache` restores and
saves that folder between runs, so the change builds no code of its own and costs no build or upkeep
time beyond the Renovate update of the action pin. The change deletes no internal code.

## Dependencies

None.
