## MODIFIED Requirements

### Requirement: The caller sets the filters and their rule
The workflow SHALL declare the required `string` input `filters`, the `string` input `predicate-quantifier` (default `some`), the `boolean` input `all-when-not-pull-request` (default `false`), the `number` input `fetch-depth` (default `20`) and the `string` input `runs-on`. It SHALL pass `predicate-quantifier` to the action, and the action SHALL fail on a value that it does not know. Empty `runs-on` SHALL select the GitHub-hosted runner `ubuntu-26.04`.

#### Scenario: The quantifier every
- **WHEN** the job `changes-fixture` of `ci.yml` runs with `predicate-quantifier: every` on a pull request
- **THEN** the filter `nothing`, whose two patterns no file matches together, is `false`

#### Scenario: A caller passes the inputs
- **WHEN** a caller workflow passes each input to `$/.github/workflows/changes.yml`
- **THEN** `actionlint` on that caller reports no error
