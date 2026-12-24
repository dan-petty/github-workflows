# Proposal

## Why

The job of `opentofu.yml` always runs in the devtools container (#279). A caller whose runner is a pod with no
Docker, such as a pod of a runner scale set with no container support, cannot run the job. Such a caller
repeats the steps of `scripts/opentofu-check.sh` in a target of its own.

## What Changes

- `opentofu.yml` takes the optional `boolean` input `container`, with the meaning that it has in `k8s-validate.yml`.
  `true`, the default, keeps the devtools container, so no current caller sees a change. `false` runs the job on
  the runner directly.
- `tests/test-container-input.sh` and `README.md` cover the input.

The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-opentofu`: the job can run on the runner with no container.
- `reusable-workflow-runner`: `opentofu.yml` is one of the workflows that take the input `container`.

## Impact

- `.github/workflows/opentofu.yml`
- `tests/test-container-input.sh`
- `README.md`

## Feasibility

The premise holds. `opentofu.yml` gave its job a fixed `container: image:` and declared no input for it, while
`ansible.yml` and `k8s-validate.yml` declare `container`. The job `Validate` of `k8s-validate.yml` v0.24.0 has the same
string expression. A private caller runs it with `container: false` on its runner scale set: the job succeeds and has
no step `Initialize containers`. The steps of `opentofu.yml` need only `tofu`, `tflint`, `trivy`, bash and git on
`PATH`: they pass on the fixture `tests/fixtures/opentofu/` for a user that is not root, with no container.

## Existing Tool Considered

The GitHub Actions key `jobs.<job_id>.container` covers the need: an expression that gives an empty string starts no
container. The regex manager of `.github/renovate.json` already reads the image in that expression. The change adds one
input and no script. It deletes no internal code.
