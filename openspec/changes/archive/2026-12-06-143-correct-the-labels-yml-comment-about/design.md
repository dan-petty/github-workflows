# Design

## Context

- The header of `templates/repository/.github/labels.yml.jinja` (lines 1-10) is the only place that tells a person where the scopes of the PR title check come from. The check reads no file (proposal.md, "Feasibility"), and the template writes the list of the caller from the answer `scopes`.
- The copy of the file in this repository, `.github/labels.yml:3-5`, names the list `.github/workflows/pr-title-caller.yml` of this repository instead, because this repository is the template source and holds no `.copier-answers.yml` (templates/README.md:184-189).
- `tests/test-repository-template.sh` renders the template with each answer set and also reads files of this repository for 2 cases (lines 214-215 and 582).

## Goals / Non-Goals

Goals:

- The header names the Copier answer `scopes` as the one source of the `scope/*` labels and of the scopes of the title check, and states that the check reads no labels file.
- A case of the template test holds the 3 texts, and 1 case refuses the old sentence, so a later edit cannot bring the false sentence back unnoticed.

Non-Goals:

- No change of `.github/workflows/pr-title.yml`, of the caller that the template renders, of the answer `scopes` or of `copier.yml`.
- No new label, no change of a label color or description, and no change of the rendered YAML beyond the comment.
- No release of this repository, and no change of the copy `.github/labels.yml`.

## Decisions

- **Name the Copier answer `scopes`, and not a file, as the source of the title-check scopes.** `copier.yml:79` is the question `scopes`, and `templates/repository/.github/workflows/pr-title.yml.jinja:12-13` writes its value plus `ci`, `deps`, `docs`, `main` and `spec` into the input `scopes` of the caller, which `.github/workflows/pr-title.yml:79` passes to the action. So one answer gives both the labels and the list.
- **Keep the sentence about `ci`, `deps`, `docs`, `main` and `spec`.** The template always writes the labels `scope/ci`, `scope/deps` and `scope/docs` (`templates/repository/.github/labels.yml.jinja:58-62`), and the caller always adds `main` and `spec` (`templates/repository/.github/workflows/pr-title.yml.jinja:13`), which need no label. The header keeps that fact with the words "with or without a label".
- **Keep the rest of the header word for word.** The lines about devops-cli, the gray color `DCDCD6` and the `copier update` commands are true, and the issue does not name them.
- **Hold the header with 4 cases of `tests/test-repository-template.sh`, read from the template source.** The script already reads files outside a render (lines 214-215 and 582). The helper `header` prints the comment block before the first line that is not a comment, on one line, so a wrapped sentence still matches: `sed -n '/^[^#]/q; s/^# \{0,1\}//; p' "$root/templates/repository/$1" | tr '\n' ' '`.
- **Assert the 3 texts of the acceptance criteria, and 1 negative.** The 3 are the answer `scopes`, the text `scope/*` and the text `no labels file`; the negative is the old sentence `PR title check accepts the scope of`, which must be absent. So the case states what the header must say and what it must not say.
- **Add the case to the list of the section `Test` of `templates/README.md`.** That list enumerates the checks of the script, also the one that reads this repository's workflows (the bullet "that this repository holds each workflow that a caller calls as a reusable workflow"), so a case without its bullet leaves the list stale.
- **Keep the copy `.github/labels.yml` as it is.** Its header already names `.github/workflows/pr-title-caller.yml` as the list of the check, which is the same rule for a repository with no Copier answers. A task confirms the sentence with a command, and the review compares the 2 files in one comment (templates/README.md, "Owners").
- **Carry the delta in `pr-title-scopes`, and not `skip_specs: true`.** The rendered header is part of what a repository takes from the template, and the acceptance criteria of the issue state 2 requirements, so the delta states them: the header names the source of the scopes, and the render keeps the labels. `openspec/specs/pr-title-scopes/spec.md:35-40` already holds the requirement `The template caller passes the scopes of the answers` with scenarios proven by `tests/test-repository-template.sh`, so the new requirement sits beside the facts that it names. `openspec validate 143-correct-the-labels-yml-comment-about --strict` printed the line `[INFO] file: skip_specs is set in .openspec.yaml: change declares no spec-level behavior changes, zero deltas accepted` while `.openspec.yaml` held `skip_specs: true`, and the plan check refuses a validation that prints an INFO line; with the delta it prints `Change '143-correct-the-labels-yml-comment-about' is valid` only.

## Rejected alternatives

- **Keep the sentence and append "the check reads no labels file".** The sentence still names "this file" as the source of the accepted scopes, so a person still edits the wrong place; the issue asks for the sentence that names the answer `scopes`.
- **Name `.github/workflows/pr-title-caller.yml` in the header of the template.** That caller is a rendered file, and the template owns it (templates/README.md:146-152): `copier update` writes it again from the answer, so an edit there is lost.
- **Name only the `scope/*` labels of the labels file.** The check accepts `main` and `spec`, which have no label, so the labels file cannot give the list.
- **Read the rendered `.github/labels.yml` in the case, and not the template source.** The acceptance criteria of the issue name the template source, and a render already fails when a change breaks the comment: `yamllint --strict` reads the rendered file (line 146 of the script), and the case `defaults: labels` compares the rendered labels.
- **Hold the header with a `git grep` of a task, and add no case.** The acceptance criteria of the issue name the case `labels template header`, and a task runs its command once, while the case holds the fact at each run of the script.
- **Change the copy `.github/labels.yml`.** Its header already holds the rule with the list `pr-title-caller.yml` that this repository passes to the check, so an edit would only reword a true sentence.
- **Set `skip_specs: true` and carry no delta.** The validation then prints an INFO line, which the plan check refuses, and the acceptance criteria of the issue state 2 requirements that no living spec holds: `openspec/specs/pr-title-scopes/spec.md` states which scopes the check accepts, and nothing states where the header says they come from.
- **Add the requirement to `template-file-owners`.** That capability owns which file of the template has which owner, and the answers `scope_descriptions`, `extra_labels` and `required_checks`. The sentence names the scopes of the title check and their source, which `pr-title-scopes` owns.
- **Change a requirement of a living spec with MODIFIED.** No living requirement states the false sentence, and `openspec/specs/pr-title-scopes/spec.md:10` already states that the job of the check checks out no file, so an added requirement holds the new fact and no existing text changes.
- **Adopt a tool that checks the comment.** The alternatives check of the issue body found none: the verdict is none and the tool is none.

## Risks / Trade-offs

- [A reword of the header fails the case] → the case asserts 3 short texts of the acceptance criteria, not a sentence, and a reword changes the 3 texts in the same pull request; the name of each case says which text is missing.
- [The case reads the template source and not the render] → the header holds no Jinja expression, so the source text is the text of each render, and the `defaults` render and its `yamllint --strict` check show that the render holds it.
- [The type `ci` of the pull request gives no release of its own (README.md:78), so a rendered repository gets the corrected comment with the next release of the template and its `copier update`] → the issue asks for the comment of the template, not for a release; this repository needs no release, because its own copy already holds the rule, and the next release of the template carries the comment to each render.
- [The comparison of the 2 headers finds a difference of wording] → the 2 headers name the same rule with the words of their own repository, and the comparison is of the rule, not of the words; the task names the 2 commands.

## Migration Plan

None: a comment of a template file, with no data and no setting. A render that exists keeps its old comment until the next `copier update`, which writes the file again, because the template owns it (templates/README.md, "Owners").
