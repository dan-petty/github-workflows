# Proposal

## Why

The workflow `k8s-validate.yml` wraps kube-linter in two custom layers (#120). `scripts/k8s-validate.sh` reads an ignore file in a format of its own, with a loop of yq and `date` calls that writes the kube-linter annotation into the rendered files. `.kube-linter.yaml` holds a CEL check, `network-policy-egress-alone`, that runs on every object kind and made the lint of 108 CustomResourceDefinitions take 283.5 s against a 300 s limit (#69). kube-linter has its own `--exclude` option and its own per-object annotation for both needs.

## What Changes

- Replace the input `kube-linter-ignorefile` of `k8s-validate.yml` with the input `kube-linter-exclude`: check names, one on each line, which the step gives to `kube-linter lint --exclude`. This is a breaking change for a caller that sets the old input.
- Delete the ignore-file loop and the expiry date of `scripts/k8s-validate.sh`.
- Delete the custom check `network-policy-egress-alone` from `.kube-linter.yaml`, its cases of `tests/test-kube-linter-config.sh` and its line in `README.md`. Keep `pvc-prune-protection`, which uses the `required-annotation` template of kube-linter.
- Replace the ignore-file cases of `tests/test-k8s-validate.sh` with cases of the exclusion.
- Delete the change `69-scope-the-egress-policy-lint-check`, which plans the scope of the deleted check.
- Add the requirement `The step kube-linter turns off the checks that the caller names` to the capability `shared-workflow-k8s-validate`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: The step kube-linter turns off the checks that the caller names

## Impact

- Code: `scripts/k8s-validate.sh`, `.github/workflows/k8s-validate.yml`, `.kube-linter.yaml`
- Tests: `tests/test-k8s-validate.sh`, `tests/test-kube-linter-config.sh`
- Docs: `README.md`
- Callers: dan-petty/infra sets `kube-linter-ignorefile` and moves to `kube-linter-exclude` after the release.

## Feasibility

- `kube-linter lint --help` of kube-linter 0.8.3 lists `--exclude` as an option that turns off a check by name. The run of `tests/test-k8s-validate.sh` shows that a workload with no liveness probe fails, and passes with `no-liveness-probe` excluded.
- kube-linter 0.8.3 accepts a name that is no check and excludes nothing, so a typo fails closed: the finding stays.
- The README says kube-linter has no exception for one object in a config file. The annotation `ignore-check.kube-linter.io/<check>` on the object is the per-object form, and a chart value or the manifest of the owner sets it.
- Not checked here: the release tag and the move of dan-petty/infra to the new input.

## Existing Tool Considered

kube-linter 0.8.3 (Apache-2.0, maintained) covers the need with `--exclude`, `checks.exclude` and the annotation. The change builds no code and deletes about 70 lines of shell and one CEL check.

## Dependencies

None.
