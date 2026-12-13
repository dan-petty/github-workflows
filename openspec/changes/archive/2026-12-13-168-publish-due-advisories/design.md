# Design

## Decision: pass the permission as a forwarded input

Pass `permission-repository-advisories: write` to `actions/create-github-app-token`. The action forwards each `permission-*` input, and gh-aw sends this one the same way.

Rejected: fork the action to declare the input. A fork adds code to keep and a pin that Renovate cannot move.
Rejected: mint a JWT in a script. It repeats the token exchange of the action.

## Decision: one script, two modes

The script selects with no request, and sends the requests only with `--apply`. The test asserts the rule offline, and asserts the loop with a stub `gh`. Rejected: inline shell in the workflow. No offline test can assert it.

## Decision: report a failed mint with a check step

The mint step runs with `continue-on-error: true`. A next step with `if: steps.app.outcome == 'failure'` writes an `::error::` line that names the owner step and fails the job. Rejected: a warning and a green job. The drafts would stay unpublished and no person would see it.

## Decision: run after the release and the publish job

The job needs `release`, and also `publish` when the template renders it. With a publish job, the job runs only when `publish` succeeded, because a consumer release can stay a draft until the publish workflow publishes it, and an advisory must not become public before its release. Rejected: a schedule. It can publish an advisory before its release.

## Decision: name only published advisories

The log and the step summary of a public repository are public. They name the ids of the published drafts only. For each other draft they give the count and the reason code.
