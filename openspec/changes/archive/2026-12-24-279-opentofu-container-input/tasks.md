# Tasks

## 1. Run the job with no container

Kind: behavior. Changes: `tests/test-container-input.sh`, `.github/workflows/opentofu.yml`.

- [x] 1.1 `tests/test-container-input.sh` fails when `opentofu.yml` has no input `container`, no expression that reads it, or
  an image that the regex manager of Renovate does not read.
  - Verification: `$ tests/test-container-input.sh`
- [x] 1.2 `opentofu.yml` takes the input `container`, and its job runs in the devtools container only when it is true.
  - Verification: `$ tests/test-container-input.sh`
  - Verification: `$ actionlint .github/workflows/opentofu.yml`
  - Verification: `$ zizmor --offline .github/`

## 2. Document the input

Kind: documents. Changes: `README.md`.

- [x] 2.1 The sections "Call the reusable workflows" and "`opentofu.yml`" name the input.
  - Verification: `$ grep -n -F 'container' README.md`

## Workflow follow-up

- Pending a person: the merge of the pull request, because the merge of a pull request outside homelab stays with a
  person.
- Pending an agent: after the release, pin `opentofu.yml` at the new tag in a caller with a runner scale set, and pass
  `container: false` and the runner in `runs-on`. `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs` must give the job
  `OpenTofu` the conclusion `success` and no step `Initialize containers`.
