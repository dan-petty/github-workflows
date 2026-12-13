# Proposal: #185

## Why

Issue #185: no check reads `templates/repository/.github/renovate.json`. The job `workflows` of `.github/workflows/ci.yml` gives the Renovate validator only the files that the input `renovate-config-files` names, and that list does not hold the template file. A wrong key or type in the template reaches each consumer, and the error shows only when Renovate reads the file there.

## What Changes

- `.github/workflows/ci.yml`, job `workflows`: the block scalar of the input `renovate-config-files` gets the line `templates/repository/.github/renovate.json`. The action `suzuki-shunsuke/github-action-renovate-config-validator` that `lint.yml` already pins then validates the file with `--strict`.
- The comment above the job names the template file.
- The change alters no behavior a consumer observes: it adds a CI check on a file of this repository. It has no spec delta and sets `skip_specs: true` in `.openspec.yaml`.
- The release-please part of #185 (check-jsonschema on the rendered `release-please-config.json` and `.release-please-manifest.json`) needs check-jsonschema in the devtools image. It is work of #187 and is out of scope here, so this pull request does not close #185 on those lines.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None.

## Impact

- `.github/workflows/ci.yml` only. No workflow input, template question or output changes, so no consumer must follow it.

## Feasibility

- The premise holds at `origin/main`: `yq '.jobs.workflows.with."renovate-config-files"' .github/workflows/ci.yml` lists `tests/fixtures/renovate/extra.json`, `renovate/base.json` and `renovate/k8s.json`, and not the template file.
- `templates/repository/.github/renovate.json` has no `.jinja` suffix, so Copier copies it as it is and the source file equals the render.
- `lint.yml` passes the input to the action, which validates each given file with `--strict` and reads no preset that the file extends.
- The first check fails on the base commit: the `grep -x` of the verification below exits 1 before the edit and exits 0 after it.
- No open pull request covers the Renovate part of #185: `devops gh pr list --state open` lists no pull request on this file.

## Existing Tool Considered

`suzuki-shunsuke/github-action-renovate-config-validator` covers the need. `lint.yml` already pins it, so the change adds no tool and no step, and it deletes no internal code.
