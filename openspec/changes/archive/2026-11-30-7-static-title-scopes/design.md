# Design

## Context
The title check reads the pull request through the API. Its only other input was the scope list, which the job built from a file of the caller.

## Decisions
**The input `scopes` is required and has no default.** The action accepts each scope when it gets no list. A caller that does not pass the input fails at once, so it cannot lose the check of the scope in silence.

**An empty value stays possible, and the document says so.** `required` refuses a missing input, not an empty one. The template always renders the five scopes of every repository, so a rendered caller never passes an empty value.

**The caller of the template computes the list.** The caller and the labels file come from one render of one answer. The list has each scope once, in sort order.

**The workflow gets no input for the single-commit check.** A repository with the settings baseline of the template takes the squash subject from the title, so the check guards nothing there.

**The caller of the template passes `vars.RUNNER`.** An unset variable gives an empty value, which selects `ubuntu-26.04`. A repository moves the check to its own runner with no change of a file that the template owns.

**release-please keeps the major version at 0.** With `bump-minor-pre-major`, the breaking change releases `v0.4.0`.

Rejected alternatives:
- A default of the five scopes of every repository: a caller that passes nothing starts, and then refuses each title with a scope of its own.
- A step that fails on an empty list: a rendered caller cannot pass one, and the step is code that guards a value that a person writes on purpose.
- An input that turns the single-commit check on: it keeps a path for the setting `COMMIT_OR_PR_TITLE`, which the settings baseline does not use.
- Reading the labels file in the action step: the action has no input for a file.
- commitlint `scope-enum`: a second tool for a check that the action has.
- A test that reads a workflow of this repository: `openspec/config.yaml` takes a validator command or a live check as the proof of a workflow scenario.

## Risks
- Renovate reads `v0.4.0` as a minor update. A caller that a person wrote gets the pin in a group with other updates, and the whole group waits until the caller passes `scopes`.
- A caller that a person wrote, in a repository that requires no title check, can merge a pin that does not start. The repository template writes the pin and the inputs together, and its Renovate preset leaves that pin to `copier update`.
- A person who adds a `scope/*` label to this repository must add the scope to `pr-title-caller.yml` too. The comment of the labels file says so.
