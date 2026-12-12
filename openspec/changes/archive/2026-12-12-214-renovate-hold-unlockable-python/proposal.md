# Proposal: #214

## Why
A Renovate pull request that raises a Python pin above the cap of another package fails `renovate/artifacts`, because `uv` finds no solution for `uv.lock`. Each repository then skips the release by hand with an `allowedVersions` clause: dan-petty/devops-cli needed `!=4.2.6, !=4.2.7, !=4.2.8` for `fastmcp` and more for `opentelemetry-*` (dan-petty/devops-cli#9574). Each new release needs one more clause, and a range cap leaves the pin old after the cap lifts. `renovate/base.json` has no rule for this, so each repository that extends it has the problem.

## What Changes
- `renovate/base.json`: a rule for the `pep621` manager sets `prCreation: "status-success"` and `internalChecksAsSuccess: true`, and the file sets `statusCheckWhen.artifactError: "always"`. Renovate opens the pull request of a Python update only when `renovate/artifacts` is green.
- `renovate/base.json`: the group `python dependencies` leaves the `pep621` manager out (`!pep621`). A group is one branch, so one unlockable update would hold the others.
- `tests/test-renovate-presets.sh`: two cases check these relations.
- `renovate/README.md`: names the behavior.
- The template `templates/repository/.github/renovate.json` extends `renovate/base`, so each rendered repository gets the rule with no template change.

## Capabilities
No capability changes: no spec of `openspec/specs/` names the preset `renovate/base.json`.

## Impact
- A Python update of a repository with `uv.lock` that `uv` cannot lock opens no pull request, and opens one when it locks. Each repository can delete its skip rules for caps of other packages.
- Each `pep621` minor and patch update has its own pull request, where the group `python dependencies` had one for all. Repositories with many Python dependencies get more pull requests, each with auto-merge. The managers without a lock file (`pip_requirements`, `pip-compile`) keep the group and `prCreation: immediate`.
- A `pep621` update opens one Renovate run after its branch: Renovate sets the status on a run and opens the pull request on the next one.
- Repository with `pep621` and no lock file: Renovate runs no artifact update, and `statusCheckWhen.artifactError: always` should still set the green status. This is not proven (see Feasibility).

## Feasibility
- `tests/test-renovate-presets.sh` fails on `main` for the two new cases and passes (19 of 19) with the change.
- `renovate-config-validator --strict --no-global renovate/base.json` (Renovate 44.239.2) exits `0`.
- The same rule runs in dan-petty/devops-cli since #9578: `uv lock` fails for `fastmcp==4.2.9` and `tenacity==9.2.1`, and the first run of Renovate there shows the hold.
- Renovate documentation: `status-success` opens the pull request only if all tests pass; `renovate/artifacts` is the status of an artifact error; `statusCheckWhen.artifactError: "always"` sets it green on success.
- Not proven before the merge: a green status on a repository with `pep621` and no lock file. Renovate opens no pull request for its updates if the status is missing: revert this change.

## Existing Tool Considered
Renovate `prCreation`, `statusCheckWhen`, `internalChecksAsSuccess` and `matchManagers` negation cover the need. The new code is two jq cases in the existing test script.
