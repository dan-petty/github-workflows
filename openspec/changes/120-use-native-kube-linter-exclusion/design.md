# Design

## Decisions

- **Pass `--exclude` to kube-linter.**: It is the native option, and it needs no yq, no date compare and no write into the rendered files.
- **Drop the expiry date.**: kube-linter has no such field. The comment of the caller names the issue that removes the exclusion, and a Renovate bump of the chart is the review trigger. trivy keeps its own `expired_at` in its own ignore file.
- **Delete `network-policy-egress-alone`.**: The check guards a fault of one network policy controller at run time (dan-petty/devops-cli#6707), not a rule of a manifest. It runs a CEL expression on every kind and costs 283.5 s on a tree of 108 CustomResourceDefinitions.
- **Keep `pvc-prune-protection`.**: It uses the `required-annotation` template of kube-linter and costs one regular expression.
- **A name that is no check excludes nothing.**: kube-linter 0.8.3 does not reject it, so a typo keeps the finding and fails closed.

## Rejected alternatives

- **Scope the egress check to NetworkPolicy (#69).**: It keeps a custom CEL check for a runtime fault.
- **Keep the ignore file and fix its bugs.**: It keeps a format that no open tool reads.
- **A `checks.exclude` list in the shared config.**: It turns a check off for each caller.

## Security

The exclusion turns off a check for each object of a caller. The caller names each check in its own workflow file, which a person reviews, and the shared config keeps each default check.
