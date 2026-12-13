# Design

## Decision: use the form `$/` and delete the ignore

Use `uses: $/.github/workflows/<workflow>.yml` for each local call, in this repository and in the template.

Rejected: keep `./` with a zizmor ignore. The ignore hides a finding of zizmor, and its reason (actionlint 1.7.12 refuses the form) no longer holds: actionlint 1.17.1 reported an unknown input of a call in the form `$/` on 2026-12-03.

## Decision: change the specs with MODIFIED deltas

Nine living specs quote the form `./.github/workflows/` in a scenario. The delta of each holds the whole requirement with the new form, so no document states the old form.
