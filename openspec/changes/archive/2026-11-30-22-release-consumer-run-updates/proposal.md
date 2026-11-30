# Proposal: release the updates of consumer-run tools

## Why
A caller of a reusable workflow runs the actions and the tools of the release tag that it pins. The shared Renovate preset of dan-petty/infra gives each update the prefix `chore(deps):`, and release-please makes no release for the type `chore`. So an update of an action or a tool of a reusable workflow reaches no caller until another change makes a release. The owner rule of dan-petty/infra#217 stays: this repository releases only when a workflow or the template changes. This change closes #22.

## What Changes
- Three new package rules of `.github/renovate.json` set `commitMessagePrefix` to `fix(deps):` and `additionalBranchPrefix` to `released-`:
  - the manager `github-actions` on each file of `.github/workflows/` other than `ci.yml`;
  - the manager `mise` on the tools that a reusable workflow installs: actionlint, helm-unittest, helm, kube-linter, kubeconform, kustomize, promtool, shellcheck, trivy and yq, and zizmor, which `mise.toml` and `lint.yml` of #21 hold;
  - each file of `templates/`.
- The section "Releases" of README.md describes which update makes a release.
- Each other update keeps the prefix of the shared preset: an update of `ci.yml`, of gitleaks, jq, Node and uv, of a Python tool, and lock file maintenance. A security update has the prefix `fix(deps):` of the preset in each file, as before.

## Capabilities
- `template-source` (modified): the new requirement "An update that a caller runs makes a release".

## Impact
- Renovate opens an update that a caller runs as `fix(deps):` on a branch `renovate/released-*`, and its merge makes a patch release. A caller then gets a pull request that moves its pins.
- An update of an action that `ci.yml` and a reusable workflow use comes in two pull requests.
- The one pin of `templates/` is the hook release of `.pre-commit-config.yaml`, a file that the repository owns after the first copy. Its release gives the pin to a new repository. A rendered repository gets no change of that file.
- The type of this change is `ci`, so it makes no release.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-11-30.
- The release run of commit 019dbfb logs `No user facing commits found since 7b87b8c - skipping` (7b87b8c is the release v0.2.0), although the commits after it change `k8s-validate.yml`, `pr-title.yml`, `mise.toml` and `mise.lock`.
- `renovate/base.json` of dan-petty/infra sets `commitMessagePrefix: "chore(deps):"`. In Renovate 45.6.0, `branchName` is `{{{branchPrefix}}}{{{additionalBranchPrefix}}}{{{branchTopic}}}`, and a group sets only `branchTopic`, so the prefix also divides a group.
- `renovate-config-validator --strict` of Renovate 45.6.0 accepts `.github/renovate.json`.
- A run of Renovate 45.6.0 with `--platform=local`, no token and the preset from GitHub, on a copy of the repository. A custom datasource gave a newer patch and minor release of each GitHub dependency, because a GitHub lookup needs a token. The copy held a stand-in `lint.yml`, zizmor in `mise.toml`, and an older Node and yamllint. With the config of `main`, each of the 37 branches had `chore(deps)`, and the branch `renovate/github-actions` held `ci.yml` and each reusable workflow. With this change, the run gave 43 branches: each update of a reusable workflow, of a listed tool and of `templates/` was on a branch `renovate/released-*` with `fix(deps)`, and each other update, also lock file maintenance, on a branch with no `released-` with `chore(deps)`.

## Existing Tool Considered
The Renovate options `packageRules`, `matchFileNames`, `matchDepNames`, `commitMessagePrefix` and `additionalBranchPrefix` cover the need. The change adds no code and deletes none.
