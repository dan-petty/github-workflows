# Tasks

## 1. Scope the egress check to NetworkPolicy

Kind: other. Reads: `.kube-linter.yaml`, `tests/test-kube-linter-config.sh`, `.github/workflows/ci.yml`, `README.md`. Changes: `.kube-linter.yaml`, `tests/test-kube-linter-config.sh`.

- [ ] 1.1 Set `scope.objectKinds` of the check `network-policy-egress-alone` in `.kube-linter.yaml` to `[NetworkPolicy]`, in place of `.kube-linter.yaml:51:objectKinds: [Any]`. Add one comment line above `scope:` that says the expression reads a NetworkPolicy only. Keep the expression, including the kind test at `.kube-linter.yaml:54:object.kind == "NetworkPolicy" &&`. Add one line to the header of `tests/test-kube-linter-config.sh` that says the check runs on NetworkPolicy objects only, and keep the ten cases and the count line at `tests/test-kube-linter-config.sh:75:echo "$((cases - failures)) of $cases cases passed"`. In the devtools image at the repository root, run `tests/test-kube-linter-config.sh`; it must exit 0, print `ok both-types-with-egress`, and print `10 of 10 cases passed`
  - Verification: `$ ! git grep -n -I -F -w Any .kube-linter.yaml` passes

## Criteria

- Group 1: The scope of `network-policy-egress-alone` names `NetworkPolicy` only.
- Group 1: The test of the config shows that the check still refuses a NetworkPolicy with egress rules and the type Ingress.
- Pending person: A release holds the change, and dan-petty/homelab pins it., release-please publishes the tag after the merge, and a person pins that tag in dan-petty/homelab; no test of this repository can assert either step.
