# Design

## Decisions

- The input is `container`, a `boolean` with the default `true`, and the job takes the expression of `k8s-validate.yml`.
  So each workflow that takes the input has the same name, type and meaning, and Renovate reads the image with
  the same regex manager.
- `tests/test-container-input.sh` tests the input with the other workflows. It fails when the input, the expression
  or the match of the regex manager is missing.
- `ci.yml` has no call of `opentofu.yml` with `container: false`. The GitHub-hosted runner holds no OpenTofu,
  tflint or trivy, so the call cannot pass there. The call `K8s check host` does not cover this form: it runs only
  the job `Repository checks`, which has the mapping `container: image:`, and it skips the job `Validate`, which has
  the string. So a call on a runner scale set after the release is the live check of the input.

## Rejected alternatives

- A second job with no container: it repeats each step of the job, and the two copies drift. Rejected.
- The mapping `container: image:` with the expression: it also starts no container when the image is empty, but the other
  workflows with this one input use the string. Rejected, because it gives a second form for the same input.
- The default `false`: a caller on a GitHub-hosted runner then has no tools. Rejected.
- A step that installs the tools on the runner: the caller then gets tool versions other than those of the image.
  Rejected.
