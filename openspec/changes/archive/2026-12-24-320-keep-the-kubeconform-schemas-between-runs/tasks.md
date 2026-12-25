# Tasks

## 1. Read the schemas of kubeconform from a cache folder

Kind: behavior. Changes: `tests/test-k8s-validate.sh`, `scripts/k8s-validate.sh`.

- [x] 1.1 `tests/test-k8s-validate.sh` fails when a run with a full cache and a blocked network does not pass on a built-in
  kind, a custom resource and a `CustomResourceDefinition`, when a resource with no schema passes, or when the cache
  folder does not exist at the start of kubeconform.
  - Verification: `$ tests/test-k8s-validate.sh`
- [x] 1.2 `check_kubeconform` makes the folder, gives it to kubeconform with `-cache`, and gives the template that selects
  the URL from the API group as the first schema location.
  - Verification: `$ tests/test-k8s-validate.sh`
  - Verification: `$ shellcheck scripts/k8s-validate.sh tests/test-k8s-validate.sh`

## 2. Keep the cache folder between runs

Kind: workflows. Changes: `.github/workflows/k8s-validate.yml`.

- [x] 2.1 The job `Validate` restores the folder from a cache of the same ISO week before the step `Run kubeconform`, and
  saves it after the step when the folder holds a new schema.
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`
  - Verification: `$ yamllint --strict .github/workflows/k8s-validate.yml`
  - Verification: `$ pre-commit run check-yaml --all-files`

## 3. Document the cache

Kind: documents. Changes: `README.md`.

- [x] 3.1 The section "`k8s-validate.yml`" tells which schemas a run downloads, the age limit of the cache and the variable
  of a local run.
  - Verification: `$ grep -n -F 'KUBECONFORM_CACHE' README.md`

## Workflow follow-up

- Pending a person: the merge of the pull request, because the merge of a pull request outside homelab stays with a
  person.
- Pending an agent: after the release, pin `k8s-validate.yml` at the new tag in a caller. In the second run of a week,
  `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs` must give the step `Save the schema cache` of the job `Validate`
  the conclusion `skipped` or `success`, and the step `Run kubeconform` the conclusion `success`.
