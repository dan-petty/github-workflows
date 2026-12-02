## ADDED Requirements

### Requirement: The egress check runs on NetworkPolicy objects only
The custom check `network-policy-egress-alone` in `.kube-linter.yaml` MUST set `scope.objectKinds` to `[NetworkPolicy]`, so that kube-linter runs its CEL expression on NetworkPolicy objects only. The check MUST keep the test `object.kind == "NetworkPolicy"` in the expression, and it MUST report a NetworkPolicy that has egress rules and the type Ingress.

#### Scenario: The scoped check still refuses a NetworkPolicy with egress rules and the type Ingress
- **WHEN** The command `bash tests/test-kube-linter-config.sh` runs in the devtools image, and its case `both-types-with-egress` lints a NetworkPolicy with the types Ingress and Egress and one egress rule
- **THEN** The command exits 0, the case prints `ok both-types-with-egress`, and the last line reads `10 of 10 cases passed`

#### Scenario: The scoped check admits an egress-only NetworkPolicy
- **WHEN** The command `bash tests/test-kube-linter-config.sh` runs in the devtools image, and its case `egress-only` lints a NetworkPolicy with the type Egress only and one egress rule
- **THEN** The command exits 0, the case prints `ok egress-only`, and the last line reads `10 of 10 cases passed`
