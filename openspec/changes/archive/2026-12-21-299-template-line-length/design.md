# Design

## Decisions

A comment on each `uses:` line of a caller of this repository. The line holds a commit SHA and a tag, and neither can be shorter.

## Rejected alternatives

- Raise `line-length` in `.yamllint.yaml`: it loosens the check for each file of each consumer, and `.yamllint.yaml` of a consumer is its own file.
- Fold the line with a YAML block scalar: the github-actions manager of Renovate reads a `uses:` value on one line.
