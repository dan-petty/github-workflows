# Proposal

## Why

Issue #11: the template renders `github/repository.yaml`, a copy of the GitHub settings of a repository. ADR 0041 of dan-petty/devops-cli gives these settings to the OpenTofu roots of dan-petty/homelab, and `devops repos onboard` sets the few that the provider cannot hold. Since devops-cli 0.430.0, no tool reads the file, so it is a second copy that can drift.

## What Changes

- **BREAKING**: the template renders no `github/repository.yaml` and asks no question `required_checks` or `code_coverage`. A devops-cli before 0.430.0 cannot use a release with this change.
- Delete the root `github/repository.yaml` of this repository.
- `tests/test-repository-template.sh`: the exact file list has no settings file, and a new case checks the exact keys of `.copier-answers.yml`. The cases of the settings file go. The refusal at `copier update` keeps its case, with the answer `scopes`. The name of the title check keeps its case, with no ruleset.
- `README.md`, `templates/README.md`, `copier.yml` and the comments of three workflows name the ruleset `main` and its OpenTofu root.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `template-file-owners`: the template holds no setting of a repository.
- `ci-check-names`: the requirement of the ruleset names the OpenTofu root in dan-petty/homelab.

## Impact

Each repository of the template. `copier update` deletes `github/repository.yaml` and removes the two stored answers. The required checks of the ruleset `main` do not change, because the file does not set them.

## Feasibility

- devops-cli 0.430.0 reads neither the file nor a schema: its spec `repos-onboard` requires it, and `devops repos onboard dan-petty/devtools --plan --template-ref <tag>` gives each row the same state for a render with the file and one without it.
- devops-cli 0.423.7 gives 7 rows the state `not readable` for the render without the file.
- `copier update` (Copier 9.19.1) of a copy of danielpetty.com, devcontainer-features, devops-cli, dotfiles, dreamscaper, homelab and infra deletes the file and the two answers.
- `copier update` of dan-petty/resume fails with each release, also with 0.27.1: Git there uses SHA-256 objects, and Copier compares with a repository of SHA-1 objects. `copier recopy` works and deletes no file, so that repository deletes the file by pull request.
- `templates/github-repository.schema.json` is absent since #213.
- The root `tf/github/dan-petty` is in dan-petty/homelab. dan-petty/infra holds only the module `github-repository`.

## Existing Tool Considered

Copier (MIT) already deletes a file that a template no longer renders. OpenTofu with the module `github-repository` holds the settings. The change writes no code and deletes 2 files and 2 questions.
