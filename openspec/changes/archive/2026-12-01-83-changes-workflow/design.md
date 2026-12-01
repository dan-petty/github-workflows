# Design

## Decisions
- **One JSON object for the output.** A `workflow_call` output is one string for each name, and a called workflow cannot give a list of names that the caller picks. The caller reads one filter with `fromJSON(needs.<job>.outputs.changes).<filter>`. The values are booleans, so a condition needs no comparison with the text `'true'`.
- **A failed job gives `{}`.** The output is `jobs.changes.outputs.changes || '{}'`. `fromJSON('')` is an error in a condition, and `fromJSON('{}').<filter>` is null, so the job that needs the filter is skipped and the gate fails on the failed call.
- **The workflow decides the event.** A pull request needs the API and no checkout. A push needs git and a checkout with the history of the event. A manual run has no base. These are the rules that each caller wrote again, so they are the reason for the workflow.
- **A tag gives each filter as true.** The action compares a tag with the merge base of the default branch, which is the tag commit itself on a release, so each filter would read as false and each later job would be skipped with no error.
- **A filter named `changes` fails.** The action sets the output `changes` for the list of matches, so a filter of that name would overwrite it. The result step fails with a message instead of giving a wrong value.
- **The calling job has no condition.** A skipped job gives an empty output, and `fromJSON('')` is an error that fails the run when the condition of a later job reads it. The workflow cannot turn a skipped call into `{}`, so the README tells the caller.
- **No base gives each filter as true.** `all-when-not-pull-request` is homelab's rule for each event that is not a pull request. A manual run of infra and of this repository runs every job, so each other event gives the same result without an input.
- **The names of the filters come from the action.** With no comparison, the job runs the action with `base: HEAD`, which compares only uncommitted files. The action then parses the YAML text itself and sets one output for each filter, and the result step sets each to true. No second YAML parser runs in the job.
- **The filters are the outputs that have a `<filter>_count`.** The action sets `<filter>_count` for each filter and the output `changes` for the list of matches. This tells a filter from the list without a list of names.
- **`jq` makes the object.** `jq` is on each GitHub-hosted runner and in the tools image of the self-hosted runner. The step reads the outputs through an environment variable, so no value goes into the script text.
- **`runs-on` is an input,** as in the other workflows, so a caller can use its own runner.
- **No `list-files` input.** No caller needs the changed files today. The one job that reads them, the Feature tests of devcontainer-features, selects its tests from them and stays in its own workflow.
- **The permissions are `contents: read` and `pull-requests: read`.** A called workflow cannot raise them, so each caller grants both, even on a run where the job reads one.
- **The fixture is two calls.** The first call uses the defaults and the quantifier `every`, and tests the API and git. The second adds `all-when-not-pull-request`. The filter `nothing` matches no file only under `every`, so the fixture also tests the input `predicate-quantifier`.

## Rejected alternatives
- **A composite action.** The caller then chooses the runner, the permissions and the steps again, and the check has no name.
- **One output for each filter.** A called workflow declares its outputs, so it cannot know the names of the filters of a caller.
- **Writing the files list with `git diff` and matching with shell globs.** It builds again what dorny/paths-filter does, with other glob rules than the callers have today, and drops the API path of a pull request.
- **`yq` to read the names of the filters.** The runner of a caller may have no `yq`, and the action already parses the text.
- **The job `Changes` skipped on a manual run, as infra did.** Each condition then repeats the event. The workflow gives true and the conditions need nothing else.
