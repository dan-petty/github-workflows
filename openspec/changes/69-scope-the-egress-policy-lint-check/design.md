# Design

## Decisions

- **Narrow `scope.objectKinds` of `network-policy-egress-alone` to `[NetworkPolicy]`.**: The CEL expression reads only a NetworkPolicy, and the issue records 56.4 s in place of 283.5 s with the same 153 findings. The other check narrows its scope the same way at `.kube-linter.yaml:36:objectKinds: [PersistentVolumeClaim]`.
- **Keep the `object.kind == "NetworkPolicy"` test in the CEL expression.**: It is correct under the narrow scope, and it keeps the expression correct if a caller copies it into a config with a wider scope.
- **Keep the ten cases of `tests/test-kube-linter-config.sh` and add none.**: `tests/test-kube-linter-config.sh:63:policy 1 both-types-with-egress` already asserts the finding for a NetworkPolicy with egress rules and the type Ingress, and `tests/test-kube-linter-config.sh:67:policy 0 egress-only` asserts the admitted form.
- **Add one header line to `tests/test-kube-linter-config.sh` that says the check runs on NetworkPolicy objects only.**: The header names the behavior of each custom check at `tests/test-kube-linter-config.sh:4:The custom check network-policy-egress-alone`, and the scope belongs there for the next reader.
- **Give the group the kind `other`.**: The group changes a config file and a test header and no code under `src/`. A `manifest` group would need a `uv run devops ci test` verify, and this repository holds no uv project at `README.md:718:This repository holds no`.
- **Verify the group with `! git grep -n -I -F -w Any .kube-linter.yaml`.**: The literal `Any` holds one line of the staged tree, `.kube-linter.yaml:51:objectKinds: [Any]`, so the negative search fails before the change and passes after it. The `uv run devops ci test` form cannot run in this repository, and the CI job runs the script directly at `.github/workflows/ci.yml:282:run: tests/test-kube-linter-config.sh`.
- **Add the requirement to the capability `shared-workflow-k8s-validate`.**: That capability owns the workflow `k8s-validate.yml`, which lints with this config, and `read_spec` listed six requirement names, none of which names the check.
- **Keep `README.md` unchanged.**: `README.md:296:a NetworkPolicy with egress rules must not have the type` states the rule, and the narrow scope keeps that rule as it is.
- **Plan no code for the release tag and the pin in dan-petty/homelab.**: release-please publishes the tag after the merge, and no test of this repository can assert a tag or a pin of another repository offline.

## Rejected alternatives

- **Exclude the check with `checks.exclude`.**: `.kube-linter.yaml:14:Do not exclude a check here to pass a finding.` and `.kube-linter.yaml:12:kube-linter takes no exception for one object in this file` say that an exclusion turns the check off for all objects.
- **Keep the scope `Any`.**: `.kube-linter.yaml:51:objectKinds: [Any]` keeps the run on each object, and the issue records 283.5 s against the 300 s limit.
- **Add a CustomResourceDefinition case to the config test.**: The expression guards on `.kube-linter.yaml:54:object.kind == "NetworkPolicy" &&` and returns an empty string for another kind, so the case asserts no difference.
- **Remove the `object.kind` test from the CEL expression.**: The issue asks for the scope only, and the test costs no run under the narrow scope.
- **Verify the group with `uv run devops ci test tests/test-kube-linter-config.sh`.**: This repository holds no uv project at `README.md:718:This repository holds no`, and the CI job runs the script directly at `.github/workflows/ci.yml:282:run: tests/test-kube-linter-config.sh`.
- **Verify the group with a `! git grep` search for the whole old line.**: The old line `.kube-linter.yaml:51:objectKinds: [Any]` holds the brackets `[` and `]`, which the `! git grep` form refuses, so the literal is the word `Any` alone.
- **Add a behavior group that changes code for the scope.**: The scope changes no output that a test can assert offline: the case `tests/test-kube-linter-config.sh:63:policy 1 both-types-with-egress` already holds the finding, and the expression admits every other kind at `.kube-linter.yaml:54:object.kind == "NetworkPolicy" &&`.

## Unchanged references

- `README.md` (check description): Line 296 describes the rule of the check, and the narrow scope keeps that rule.

## Security

The change keeps the check and its finding, so no trust boundary moves: kube-linter reads the rendered manifests that the caller's repository holds, and the narrow scope runs the same expression on NetworkPolicy objects only. A person must confirm that the check still reports a NetworkPolicy with egress rules and the type Ingress, and that no other check in `.kube-linter.yaml` lost its scope. The case `both-types-with-egress` of `tests/test-kube-linter-config.sh` fails if the check misses that policy.
