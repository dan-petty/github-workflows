# Design

## Decisions

- The input is a boolean named `container`. `${{ inputs.container && 'IMAGE' || '' }}` gives the image when
  the input is true, and the empty string when it is false; an empty `container:` starts no container.
  A caller with the runner name in the variable `RUNNER` passes `container: ${{ vars.RUNNER == '' }}`.
- The image reference stays one string in the expression, with its tag and digest, so one Renovate regex
  manager reads it. `tests/test-container-input.sh` fails when the string, the manager or the package rule
  changes in a way that stops the update.
- The line is longer than the 120 characters of `yamllint`, so a `# yamllint disable-line rule:line-length`
  comment precedes it.

## Rejected alternatives

- A second set of workflows with no container: it doubles the files and the pins, and the two sets drift.
  Rejected because each future change has to be made twice.
- A `runs-on` check that drops the container for a name that starts with `runner-`: the workflow would guess
  from a name. Rejected because the caller knows its runner and the explicit input is testable.
- Two jobs for one check, one with a container and one without, each chosen by `if:`: the check would get two names and the CI gate would need both. Rejected because the one job with an expression keeps one check name.
