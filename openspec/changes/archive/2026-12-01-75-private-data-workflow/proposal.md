# Proposal: share the private-data guard as a reusable workflow

## Why
This repository and dan-petty/infra each hold a copy of the private-data guard (#75): the CI job `private-data`, `scripts/private-data-scan.sh`, `tests/test-private-data-scan.sh` and `.gitleaks.toml`. A change of a rule needs a change in two repositories, and each other repository gets no guard.

## What Changes
- The new reusable workflow `private-data.yml` runs the guard on the checkout of a caller, with gitleaks of the `mise.lock` of its own commit. A caller passes the secret `PRIVATE_DOMAINS` by name.
- `scripts/private-data-scan.sh` takes a gitleaks config of the repository from `GITLEAKS_CONFIG`, which the input `gitleaks-config` sets. The config extends the shared rules with `[extend] path`, and the guard fails a config without the rule `private-ipv4`.
- The shared rules of `.gitleaks.toml` skip the folder `.workflow-source`, into which the job checks out the guard.
- `.pre-commit-hooks.yaml` publishes the hook `private-data-guard`, so a caller keeps its commit-time guard with no copy of the script.
- `ci.yml` calls the workflow in its job `private-data`, whose check becomes `Private-data guard / Scan`. The test of the rules runs in the new job `private-data-rules`, when a change touches the files of the guard.
- Renovate releases an update of gitleaks as `fix(deps)`, because a caller now runs it.

## Capabilities
- `shared-workflow-private-data` (new): the reusable workflow, the config of a caller and the hook.
- `reusable-workflow-runner` (modified): `private-data.yml` takes the input `runs-on` too.

## Impact
- No current caller changes behavior. A repository gets the scan only when it calls the workflow, so the change is not breaking, and its type is `feat`.
- A local run of the test or of the scan of this repository does not change.
- No ruleset requires the check `Private-data guard`: the ruleset `main` requires `CI gate` and the title check.
- dan-petty/infra can then delete its copy: its job calls the workflow, its pre-commit config takes the hook, and `scripts/private-data-scan.sh`, `tests/test-private-data-scan.sh` and `.gitleaks.toml` go. That change is one of dan-petty/infra, after the release.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01.
- At `main` of both repositories, `diff` finds the two scripts equal and the two tests equal. The two `.gitleaks.toml` files differ in the header comment and in four path allowlists of infra: `.ansible/`, `.terraform/`, `charts/<name>/charts/*.tgz` and `dan_petty-infra-*.tar.gz`. `git ls-files` of infra lists no file that these patterns match, so a checkout of CI and the staged changes hold none.
- gitleaks 8.30.1, `config/config.go`: `[extend] path` merges the rules and appends the allowlists of the extended file; `useDefault` and `path` together are an error; the depth of an extension is at most 2, so the config of a caller, the shared rules and the default rules fill it. gitleaks reads a relative path from the folder of the run. An allowlist with `targetRules` applies from the first config only, which is the config of the caller.
- gitleaks 8.30.1: `gitleaks stdin --enable-rule private-ipv4 --exit-code 3` exits 3 for a finding, and 1 when the config has no such rule.

## Existing Tool Considered
[gitleaks](https://github.com/gitleaks/gitleaks) does the scan and merges the configs. [gitleaks-action](https://github.com/gitleaks/gitleaks-action) scans the git history with the version that the action selects, and it adds no rule for the domains of a secret. The change builds no scanner: it moves the script that two repositories hold, and adds about 20 lines to it for the config of a caller. The change deletes the steps of the job `private-data` of `ci.yml` that run the scan.
