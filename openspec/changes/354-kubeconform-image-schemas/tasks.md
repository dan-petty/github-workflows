# Tasks

## 1. Read the schemas from a folder

Kind: behavior. Changes: `tests/test-k8s-validate.sh`, `scripts/k8s-validate.sh`.

- [x] 1.1 Replace the cases of the schema cache: with a proxy that refuses each connection, a `ConfigMap`, a `RecurringJob` and a `CustomResourceDefinition` are valid. A custom resource whose name is also the name of a built-in schema is valid. A kind with no schema, an unknown field, a duplicate key and a folder that does not exist fail. On the script before this change, 7 of the 82 cases of the test fail.
  - Verification: `$ tests/test-k8s-validate.sh` in the image of task 3.1
- [x] 1.2 Read the folder in the step `kubeconform`, with `crds/` before `kubernetes/`, and delete the location template, the list of API groups and `KUBECONFORM_CACHE`
  - Verification: `$ git grep -c raw.githubusercontent.com -- scripts .github/workflows` prints nothing

## 2. Delete the schema cache

Kind: workflows and documents. Changes: `.github/workflows/k8s-validate.yml`, `README.md`.

- [x] 2.1 Delete the four steps of the cache and the variable of the job
  - Verification: `$ actionlint .github/workflows/k8s-validate.yml`
  - Verification: `$ zizmor --offline .github/workflows/k8s-validate.yml`
- [x] 2.2 Name the folder and the order of the updates for `container: false` in the README
  - Verification: `$ git grep -c KUBECONFORM_CACHE -- README.md scripts tests .github` prints nothing

## 3. The image

Kind: workflows. Changes: each workflow that names the devtools image.

- [ ] 3.1 Move the devtools image of each workflow to the first release that holds `/usr/local/share/kubeconform`
  - Verification: `$ tests/test-container-input.sh`
- [ ] 3.2 Run `tests/test-k8s-validate.sh` in that image, with no `KUBECONFORM_SCHEMAS`
  - Verification: `$ podman run --rm -v "$PWD":/w -w /w ghcr.io/dan-petty/devtools:<tag>@<digest> tests/test-k8s-validate.sh` prints `82 of 82 cases passed`

## Workflow follow-up

- dan-petty/homelab: the runner of its scale set moves to that image before the pin of this workflow, because its calls pass `container: false`.
- dan-petty/homelab: three texts on the schema cache go away: the head comment of `.github/workflows/k8s.yml`, the sentences in `README.md:138`, and the requirement `The checks run on main each day` of `openspec/specs/pull-request-merge/spec.md:92-101`, whose two scenarios read that cache. The daily run stays.
