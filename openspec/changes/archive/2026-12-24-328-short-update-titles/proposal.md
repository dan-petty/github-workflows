# Proposal

## Why

Renovate writes titles that the shared title check refuses (#328). The check allows 72 characters. From 2026-12-15 to 2026-12-24, 9 runs of the check failed in dan-petty/infra and dan-petty/resume, on 5 titles that Renovate wrote. An agent or a person then shortens the title by hand, and the next run of Renovate can write the long one again.

`base.json` shortens the names of images and actions already. It has no rule for a pre-commit hook, for a module of a registry and for an action with a long name, and a digest update of an image says `Docker digest`.

The image of a dev container gets the word `feature` in its title, as in `update feature python to v3` of dan-petty/danielpetty.com, although no Feature changed.

A repository that pins one release of dan-petty/github-workflows in a caller and in a pre-commit hook also gets two pull requests with the same title, as dan-petty/resume did for four releases, the last time in dan-petty/resume#57 and dan-petty/resume#58.

## What Changes

- An action and a pre-commit hook name themselves without the words `action` and `pre-commit hook`. A name of more than 40 characters leaves out its owner.
- A module of a registry is named by the middle part of its source.
- A digest update of an image says `digest`.
- The callers of dan-petty/github-workflows and its pre-commit hooks are one group, so one release opens one pull request for both.
- Only a Feature of a dev container has the word `feature` in its title. The image keeps the name of an image.
- `tests/test-renovate-presets.sh` fills in the title of seven updates and checks that it fits. One more case checks the two titles of a dev container, and one the group.

No other repository needs a change, because each one reads the preset from the branch `main` of this repository. The change fits one pull request.

## Impact

- `renovate/base.json`, `renovate/k8s.json` (one description), `renovate/README.md`, `README.md` (one sentence), `tests/test-renovate-presets.sh`
- In the eight repositories that call a workflow of dan-petty/github-workflows, the branch of the callers changes from `renovate/dan-petty-github-workflows-0.x` to `renovate/github-workflows`. An open pull request on the old branch closes once, and Renovate opens it again on the new one. On 2026-12-25 two are open: dan-petty/infra#657 and dan-petty/danielpetty.com#389. The hook in dan-petty/resume moves there from the branch of the pre-commit hooks. No other update changes its branch.
- An image with a registry host keeps the words `Docker tag`, so a title can still pass the limit when the name or the tag is long, as in `update cloudnative-pg/postgresql Docker tag to v19.1-standard-trixie`.
- A short name such as `eks` says less in the title. The body of the pull request holds the full name.

## Feasibility

- The functions of Renovate 45.51.0 (`resolveConfigPresets`, `branchifyUpgrades`) gave these lengths for six sample updates with the old and the new preset: 85 and 69, 74 and 58, 73 and 66, 89 and 47, 93 and 69, 70 and 34. A caller and a hook of one release came on two branches with the old preset and on one with the new one. No run against GitHub.
- The same functions ran on each dependency of the nine repositories that extend `base.json`, with made-up updates (major, minor, patch, digest and pin). Of 1702 titles, 71 had more than 72 characters with the old preset and 13 with the new one, each of the 13 for an image with a registry host. The new preset makes no new pair of branches with the same title, and no other update comes into the group of the callers.
- `renovate-config-validator --strict` accepts the file.

## Existing Tool Considered

`commitMessageTopic` and `groupName` are settings of Renovate. The change builds no code and deletes no internal code.
