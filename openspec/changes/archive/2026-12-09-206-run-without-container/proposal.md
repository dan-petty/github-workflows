# Proposal: Run a reusable job on a runner that is the devtools image

## Why

Issue #206. The workflows `ansible.yml` and `k8s-validate.yml` set `container: image:` on each job. A pod of a
runner scale set of Actions Runner Controller (ARC) in container mode has no Docker, so GitHub cannot start the
job container, and each call of these two workflows fails on such a runner. A caller that sets `runs-on` to
its scale set, as the repository `homelab` does to pass the limit on GitHub Actions minutes of its account,
cannot use these two workflows. The pod already runs the devtools image, so the tools are on its `PATH`.

## What Changes

- `ansible.yml` and `k8s-validate.yml` get the boolean input `container`, `true` by default. The value
  `false` makes `container:` empty, and the job runs on the runner directly.
- The line `container:` of each job is an expression that holds the image reference as a string. The Renovate
  custom manager `regex` of `.github/renovate.json` reads this reference, so the pin of the devtools image
  keeps its automatic update, and the `fix(deps):` rule covers the manager, so each update makes a release.
- `tests/test-container-input.sh` checks the input, the expression and the Renovate settings. The job
  Changes output of `ci.yml` runs it.
- The README documents the input.

## Capabilities

- Modified: `reusable-workflow-runner` (added requirement), `shared-workflow-ansible` and
  `shared-workflow-k8s-validate` (the requirement of the devtools image).

## Impact

A caller that passes no `container` input sees no change. The `container: false` call is valid only when the
runner has the devtools tools, so the caller owns that choice. The change fits one pull request.

## Feasibility

A probe workflow on a branch of this repository called a reusable workflow with `container: false` and with
the default. The run with `false` had no step "Initialize containers" and ran on the host; the empty string
from the expression gives no container, as the GitHub documentation of `jobs.<job_id>.container` says for an
expression. `actionlint`, `yamllint --strict`, `shellcheck` and `zizmor --offline` report no finding on the
changed files.

## Existing Tool Considered

The input `container` of the reusable workflow is the GitHub feature `jobs.<job_id>.container` with an
expression, so it adds no tool. The cost of a copy of each workflow without a container is a second file to
keep and fix for each change; the input costs one line of expression for each job. Renovate has the custom
manager `regex`, so the change builds no update code. The change deletes no internal code.
