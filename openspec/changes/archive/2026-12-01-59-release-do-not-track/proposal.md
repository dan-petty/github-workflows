# Proposal: set DO_NOT_TRACK in the release workflow

## Why

#59: `release.yml` sets no `DO_NOT_TRACK`, and a called workflow does not get the `env` of its caller. So `gh` in the release job can report usage.

## What Changes

- `release.yml` sets `DO_NOT_TRACK: "1"` in its `env`, as `lint.yml`, `pr-title.yml` and `k8s-validate.yml` do.
- It fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-release`: the workflow turns usage reports off.

## Impact

The jobs of each caller run with `DO_NOT_TRACK`. No input, output or check name changes.

## Feasibility

- GitHub documents that the `env` of a caller workflow does not reach a called workflow (https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows).
- `gh` reads `DO_NOT_TRACK` and turns telemetry off (cli/cli source).

## Existing Tool Considered

The environment variable `DO_NOT_TRACK`, which `gh` reads. The change builds nothing and deletes no code.
