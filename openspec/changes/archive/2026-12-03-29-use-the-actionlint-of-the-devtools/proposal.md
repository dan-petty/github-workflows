# Proposal: use the actionlint of the devtools image with no work-arounds

## Why

mise 2026.11 warns that its registry tool `actionlint` is deprecated, and names the fork `jactionlint` (#29). Since the devtools image change, this repository has no `mise.toml` and no `mise.lock`: each job runs `actionlint` from the image `ghcr.io/dan-petty/devtools`. The image installs the maintained fork `github:kjanat/actionlint` 1.17.1, which knows the runner label `ubuntu-26.04` and the properties `job.workflow_repository` and `job.workflow_sha`. `.github/actionlint.yaml` still holds the work-arounds for actionlint 1.7.12.

## What Changes

- Delete `.github/actionlint.yaml`. Its label `ubuntu-26.04` and its four ignore entries of `workflow_(repository|sha)` are work-arounds that the actionlint of the image does not need.
- Link the row of actionlint in `README.md`, "lint.yml", to the fork that the image installs.
- The change alters no behavior that a consumer observes: it deletes a config file of this repository and changes a document. Thus it has no spec delta and sets `skip_specs: true`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None.

## Impact

- Config: `.github/actionlint.yaml` (deleted).
- Documents: `README.md`.
- The change fits one pull request. It goes with #65 and #66 in one pull request, because the three changes edit `README.md`.

## Feasibility

- `mise.toml` of dan-petty/devtools at the tag v1.10.4, the image tag of `lint.yml` and `ci.yml`, installs `"github:kjanat/actionlint" = "1.17.1"` (line 18). Its comment says that the registry name `actionlint` is rhysd/actionlint, with no release since 1.7.12.
- On 2026-12-03, `actionlint` 1.17.1 (kjanat fork) with an empty config file exits 0 on the workflows of this repository, and so does `actionlint` with `.github/actionlint.yaml` deleted.
- The choice between the two forks was made in dan-petty/devtools. The mise warning cannot show in this repository, because no job of it runs mise.
- The same actionlint also knows the self-repository form `uses: $/...`: on a scratch caller it reports a missing required input and an unknown input of such a call. The switch of the local calls to that form changes the spec `template-source`, AGENTS.md rule 6 and the template, so it is the follow-up item #152.

## Existing Tool Considered

The actionlint of the devtools image, the maintained fork [kjanat/actionlint](https://github.com/kjanat/actionlint) (MIT), does the check. The change builds no code. It deletes `.github/actionlint.yaml`.
