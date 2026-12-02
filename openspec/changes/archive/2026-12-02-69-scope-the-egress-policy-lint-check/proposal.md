# Proposal

## Why

The check `network-policy-egress-alone` runs its CEL expression on every object, because `.kube-linter.yaml:51:objectKinds: [Any]` scopes it to all kinds. A tree with 108 CustomResourceDefinitions then makes the lint of all chart sources take 283.5 s against the 300 s limit (#69).

## What Changes

- Set `scope.objectKinds` of the check `network-policy-egress-alone` in `.kube-linter.yaml` to `[NetworkPolicy]`, in place of `.kube-linter.yaml:51:objectKinds: [Any]`.
- Add one comment line above `scope:` in `.kube-linter.yaml` that says the CEL expression reads a NetworkPolicy only, so a CustomResourceDefinition costs no run.
- Keep the CEL expression of the check, including the kind test at `.kube-linter.yaml:54:object.kind == "NetworkPolicy" &&`.
- Add one header line to `tests/test-kube-linter-config.sh` that says the check runs on NetworkPolicy objects only, and keep the ten cases and the count line.
- Add the requirement `The egress check runs on NetworkPolicy objects only` to the capability `shared-workflow-k8s-validate`, with the run of `bash tests/test-kube-linter-config.sh` as the proof of each scenario.
- Verify the group with `! git grep -n -I -F -w Any .kube-linter.yaml`, because this repository holds no uv project and runs each check as a shell script in the devtools image.
- Plan no code for the release tag and the pin in dan-petty/homelab, because release-please publishes the tag after the merge and a person pins it there.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: The egress check runs on NetworkPolicy objects only

## Impact

- Code: `.kube-linter.yaml`
- Tests: `tests/test-kube-linter-config.sh`

## Feasibility

- The probe confirms the config path: The path `.kube-linter.yaml` is a file of the staging commit.
- The probe confirms the test path: The path `tests/test-kube-linter-config.sh` is a file of the staging commit.
- The probe gives no file for `scope.objectKinds`, because it names a YAML field and not a path: The path `scope.objectKinds` is no file of the staging commit. No commit in the history deleted or renamed it.
- `read_file` `.kube-linter.yaml` lines 40-58 showed the check at `.kube-linter.yaml:45:name: network-policy-egress-alone`, its scope at `.kube-linter.yaml:51:objectKinds: [Any]`, the narrow scope of the other check at `.kube-linter.yaml:36:objectKinds: [PersistentVolumeClaim]` and the kind test at `.kube-linter.yaml:54:object.kind == "NetworkPolicy" &&`.
- `read_file` `.kube-linter.yaml` lines 12-14 showed the rule against an exclusion at `.kube-linter.yaml:12:kube-linter takes no exception for one object in this file` and `.kube-linter.yaml:14:Do not exclude a check here to pass a finding.`.
- `search_code` `objectKinds` returned two lines only: `.kube-linter.yaml:36:objectKinds: [PersistentVolumeClaim]` and `.kube-linter.yaml:51:objectKinds: [Any]`.
- `search_code` `Any` with the path `.kube-linter.yaml` returned one hit: `.kube-linter.yaml:51:objectKinds: [Any]`. The literal `Any` of the group's verify holds this one line at the staged commit, so the negative search proves the change and passes after it.
- `read_file` `tests/test-kube-linter-config.sh` lines 55-77 showed the cases at `tests/test-kube-linter-config.sh:63:policy 1 both-types-with-egress` and `tests/test-kube-linter-config.sh:67:policy 0 egress-only`, and the count line at `tests/test-kube-linter-config.sh:75:echo "$((cases - failures)) of $cases cases passed"`.
- `references` `network-policy-egress-alone` returned three files and five lines: `tests/test-kube-linter-config.sh` (lines 4, 55 and 56), `README.md` (line 296) and `.kube-linter.yaml` (line 45). The group changes the first and the third, and a decision keeps `README.md` unchanged.
- `read_file` `.github/workflows/ci.yml` lines 40-70 showed the filter entries `.github/workflows/ci.yml:53:.kube-linter.yaml` and `.github/workflows/ci.yml:58:tests/test-kube-linter-config.sh`, so the job `kube-linter config` runs on a change to either file.
- `read_file` `.github/workflows/ci.yml` lines 262-282 showed the job at `.github/workflows/ci.yml:263:name: kube-linter config`, its step at `.github/workflows/ci.yml:282:run: tests/test-kube-linter-config.sh`, its container at `.github/workflows/ci.yml:270:image: ghcr.io/dan-petty/devtools:1.7.3` and the step limit at `.github/workflows/ci.yml:281:timeout-minutes: 3`.
- `read_file` `README.md` lines 710-760 showed the tools of the image at `README.md:713:kube-linter`, the absence of a uv project at `README.md:718:This repository holds no` and the command of the job at `README.md:756:tests/test-kube-linter-config.sh`.
- `read_file` `README.md` line 296 showed the rule that the check keeps at `README.md:296:a NetworkPolicy with egress rules must not have the type`.
- `read_spec` `shared-workflow-k8s-validate` gave its purpose and six requirement names, and none of them names the kube-linter config or this check.
- `find_issues` `kube-linter` listed `#69`, `#43` and `#46`; the titles of `#43` and `#46` name `AGENTS.md` and the trivy ignore file, so no open item changes this scope.
- The review finding `verify_form` is answered: this repository holds no uv project at `README.md:718:This repository holds no`, and the CI job runs the script directly at `.github/workflows/ci.yml:282:run: tests/test-kube-linter-config.sh` and `README.md:756:tests/test-kube-linter-config.sh`. The group's verify is now the `! git grep` form, which runs in this repository, and the run of the script is a step of the group's work.
- The verify program is `git grep` with the literal `Any`: `git` is in the image tools list of the runner, its precondition is a checkout of the repository, and it reaches no network. The pod setting is the job container `.github/workflows/ci.yml:270:image: ghcr.io/dan-petty/devtools:1.7.3` with the step limit `.github/workflows/ci.yml:281:timeout-minutes: 3`.
- The manual run of `tests/test-kube-linter-config.sh` needs `bash` and `kube-linter`; the image tools list holds both, and the same container setting applies. It reaches no network.
- The plan calls no function that needs a checkout, a client or a network.
- First check of the implementation against the real system, not run by this run: from the repository root in the devtools image, run `tests/test-kube-linter-config.sh`; it must exit 0, print `ok both-types-with-egress` and print `10 of 10 cases passed`.
- Second check against the real system: `git grep -n -I -F -w Any .kube-linter.yaml` must print no line after the change.
- The 283.5 s, the 56.4 s, the 153 findings and the 300 s limit are measurements of the issue body: not checked here. The release tag and the pin of dan-petty/homelab: not checked.

## Existing Tool Considered

kube-linter 0.8.3 (Apache-2.0, maintained, last activity 2026-11-25) covers the need: `scope.objectKinds` narrows a custom check to one object kind, and the alternatives block of the issue records the verdict `in-use`. The change builds no code: it edits one line of `.kube-linter.yaml` and one header line of the config test.

## Dependencies

None.
