# Design

## Decisions
- Put the rule in the shared preset, not in each repository: the problem is the same in each repository that extends `renovate/base`, and the template extends it already.
- Scope the rule to `pep621`, the manager that runs `uv lock`. The managers `pip_requirements` and `pip-compile` keep `prCreation: immediate`.
- Take `pep621` out of the group `python dependencies`. A group has no fallback to single updates, so a held member holds the group.
- Test relations, not values: the status must be reported and counted, and no shared group may take a held manager.

## Rejected alternatives
- A rule `allowedVersions` in each repository for each cap. It needs one more clause for each release, and a range cap leaves a pin old after the cap lifts.
- A script that reads the caps and writes `allowedVersions`. Renovate runs the resolver (`uv lock`) on each branch already.
- Keep the group `python dependencies` for `pep621`. One unlockable update holds each other update of the group.
