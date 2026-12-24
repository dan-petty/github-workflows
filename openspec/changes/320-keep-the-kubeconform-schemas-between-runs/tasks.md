# Tasks

## 1. Give kubeconform a cache folder and prove the cache offline

Kind: behavior. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`, `design.md`. Changes: `tests/test-k8s-validate.sh`, `scripts/k8s-validate.sh`.

- [ ] 1.1 Add the offline cases of the kubeconform cache to `tests/test-k8s-validate.sh`, before the implementation, and add them to the case list of its header comment. The first case seeds a cache folder with the schema of `ConfigMap` under the SHA-256 of its URL, as captured by the `Sample source:` command of `design.md`, and runs the step `kubeconform` with `KUBECONFORM_CACHE` set to that folder and with `HTTPS_PROXY` and `HTTP_PROXY` set to `http://127.0.0.1:1`, for the case `kubeconform with a full cache needs no download` (exit 0 and one file in the cache). The other cases are `kubeconform fails on a resource with no schema` on a `Widget` of `example.com/v1` with an empty cache and the same proxy (exit 1), `kubeconform receives the folder of KUBECONFORM_CACHE with -cache` with a fake kubeconform on `PATH` that prints its arguments and a folder that the step creates, and `kubeconform uses a folder of the temporary work folder when KUBECONFORM_CACHE is empty` with `KUBECONFORM_CACHE` unset and `TMPDIR` set to a folder of the test.
  - Verification: `$ tests/test-k8s-validate.sh` fails the new cases before 1.2
- [ ] 1.2 In `check_kubeconform` of `scripts/k8s-validate.sh`, set `cache` to `KUBECONFORM_CACHE` when it is non-empty and to `$work/kubeconform-cache` when it is empty; when the render has manifests, run `mkdir -p "$cache"` and pass `-cache "$cache"` to kubeconform. Add `KUBECONFORM_CACHE` to the input list of the header comment and name the cache in the `kubeconform` step description of the same header.
  - Verification: `$ tests/test-k8s-validate.sh` exits 0 and its output holds no line that starts `FAIL`
  - Verification: `$ shellcheck scripts/k8s-validate.sh tests/test-k8s-validate.sh` exits 0

## 2. Keep the cache folder between runs of the workflow

Kind: workflows. Reads: `.github/workflows/k8s-validate.yml`, `design.md`. Changes: `.github/workflows/k8s-validate.yml`.

- [ ] 2.1 In the job `Validate` of `.github/workflows/k8s-validate.yml`, add `KUBECONFORM_CACHE: /tmp/kubeconform-cache` to its `env`. After the step `Render the Kustomize roots, and lint and render the Helm charts` and before the step `Run kubeconform`, add a step with id `kubeconform-cache-week` that writes `week=<date -u +%G-W%V>` to `$GITHUB_OUTPUT`, and a step named `Cache the kubeconform schemas` that uses `actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830 # v4.3.0` with `path: ${{ env.KUBECONFORM_CACHE }}`, `key: kubeconform-${{ runner.os }}-${{ steps.kubeconform-cache-week.outputs.week }}` and a `restore-keys` prefix `kubeconform-${{ runner.os }}-`. Update the header comment of the workflow to state that the schemas are cached between runs with a weekly key.
  - Verification: `$ actionlint` exits 0
  - Verification: `$ zizmor --offline .github/` exits 0
  - Verification: `$ yamllint --strict .github/workflows/k8s-validate.yml` exits 0
  - Verification: `$ pre-commit run check-yaml --all-files` exits 0

## 3. State the cache behavior in the README

Kind: documents. Reads: `README.md`, `scripts/k8s-validate.sh`. Changes: `README.md`.

- [ ] 3.1 In the section `k8s-validate.yml` of `README.md`, beside the description of the kubeconform schemas, state that the step `Run kubeconform` keeps the schemas that it downloads in the folder `KUBECONFORM_CACHE` (`/tmp/kubeconform-cache` in the job), which `actions/cache` restores and saves under a key with the ISO week of the run, that a restore-key prefix restores the cache of the previous week, and that a resource with no schema still fails the step. Name the offline cache cases in the `K8s script` row of the table of the `Checks` section if that row does not already name `tests/test-k8s-validate.sh`.
  - Verification: `$ git grep -n 'KUBECONFORM_CACHE' -- README.md` names the sentence of the section `k8s-validate.yml`

## Workflow follow-up

- Pending an agent: after the merge, run `devops gh api repos/dan-petty/github-workflows/actions/caches --jq '.actions_caches[].key'` and post one comment with the newest key that starts `kubeconform-Linux-`, which must match `kubeconform-Linux-<ISO year>-W<ISO week>` for the week of the merge run; in the same comment give the conclusion of the step `Run kubeconform` of the job `K8s run / Validate` from `devops gh api repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs --jq '.jobs[] | select(.name == "K8s run / Validate") | .steps[] | select(.name == "Run kubeconform" or .name == "Cache the kubeconform schemas") | "\(.name): \(.conclusion)"'`, which must be `Run kubeconform: success` and `Cache the kubeconform schemas: success`.
