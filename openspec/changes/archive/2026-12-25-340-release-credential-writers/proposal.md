# Proposal

## Why

Issue #340: the message of a missing release credential names `devops repos onboard <repository> --confirm --only 5,6` for the variable and for the secret. The OpenTofu root of the owner holds the variable now, and dan-petty/devops-cli#7497 deletes row 5 of the command, so the named command then ends with an error.

## What Changes

- `.github/workflows/release.yml`: the message names one step for each missing credential, the root first.
- `tests/test-release-credentials.sh`: a new test runs the script of the step for the 4 cases. `ci.yml` runs it.
- `README.md`: the section `release.yml` names the two commands.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-release`: a requirement for the message of a missing credential.

## Impact

Each repository with the release flow: the text of one error message. No input, output or permission changes.

## Feasibility

- ADR 0041 of devops-cli gives the environment `release`, its branch policy and its variables to the OpenTofu module `github-repository` of dan-petty/infra.
- `devops tf converge --help` (devops-cli 0.428) names the allowed roots, `tf/github/<owner>` and `tf/github/<owner>-private` of homelab.
- Row 6 of the onboard command seals the stored key with `--only 6`, before and after dan-petty/devops-cli#7497.

## Existing Tool Considered

No tool applies: the change is the text of one message and its test. The change deletes no internal code.
