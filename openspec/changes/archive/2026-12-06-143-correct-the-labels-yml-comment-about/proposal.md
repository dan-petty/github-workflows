# Proposal

## Why

Issue #143: the header comment of the labels template, `templates/repository/.github/labels.yml.jinja` lines 3-5, says that the PR title check accepts the scope of each `scope/*` label "of this file". The check reads no labels file: the job `semantic-title` of `.github/workflows/pr-title.yml` (line 66) has one step, `amannn/action-semantic-pull-request` (line 75) with `scopes: ${{ inputs.scopes }}` (line 79), and no checkout, and the living spec states it (`openspec/specs/pr-title-scopes/spec.md:10`). A person who adds a scope therefore edits a file that the check never reads, while the Copier answer `scopes` gives both the labels and the title-check scopes. Copier renders the header into `.github/labels.yml` of each repository that takes the template, so one edit corrects each render. Found in the review of the template in dan-petty/devtools that the issue body names.

## What Changes

- `templates/repository/.github/labels.yml.jinja`: the header states that the Copier answer `scopes` gives both the `scope/*` labels and the list of scopes of the PR title check, which the template writes into `.github/workflows/pr-title.yml`, and that the check reads no labels file. It keeps each other fact of the header: the workflow labels of devops-cli, the scopes `ci`, `deps`, `docs`, `main` and `spec` of every repository, the gray color `DCDCD6`, and the `copier update` commands of the answers.
- `tests/test-repository-template.sh`: a helper `header` reads the header comment of a template file, and 4 cases named `labels template header: ...` assert that the header names the answer `scopes`, holds the text `scope/*` and the text `no labels file`, and holds no sentence that the check accepts the scope of a label of the file. The list of the checks at the head of the script names the case.
- `templates/README.md`: the list of the section `Test` names the case, as it names each other check of the script, also the one that reads this repository's workflows.
- `.github/labels.yml`, the copy of the template file in this repository, keeps its header, and a task confirms it with a command: it already states the same rule, that the check accepts the scopes that `.github/workflows/pr-title-caller.yml` lists, with `main` and `spec` that need no label. The review compares the 2 files in one comment (templates/README.md, "Owners").
- `specs/pr-title-scopes/spec.md` of this change: a delta that adds the requirement that the header of the labels template names the answer `scopes` as the source of the labels `scope/*` and of the scopes of the title check, and states that the check reads no labels file, with 2 scenarios: the cases of the script, and the labels of each render.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `pr-title-scopes`: the delta adds the requirement `The header of the labels template names the source of the scopes`, with its 2 scenarios. The capability already holds the scopes that the check accepts and the scopes that the template caller passes, so the sentence that says where those scopes come from belongs to it. No existing requirement of a living spec changes: `openspec/specs/pr-title-scopes/spec.md:10` already states that the job of the check checks out no file, and the delta repeats no requirement.

## Impact

- Rendered in each repository that takes the template: the header comment of `.github/labels.yml`. The labels, their descriptions and the extra labels of the answer do not change.
- This repository: `tests/test-repository-template.sh` and `templates/README.md`. `.github/labels.yml` keeps its content.

## Feasibility

- The false sentence holds at the tag that the issue names and at `HEAD`: `git show v0.8.5:templates/repository/.github/labels.yml.jinja | sed -n '3,5p'` prints `# issue the scope/* label of its Conventional Commit scope. The PR title check accepts the scope of`, `# each scope/* label of this file, and in every repository also ci, deps, docs, main and spec, with` and `# or without a label. ...`, and `git show HEAD:templates/repository/.github/labels.yml.jinja | sed -n '3,5p'` prints the same 3 lines, at lines 3-5 of the file.
- The check reads no file: `.github/workflows/pr-title.yml` names the job `semantic-title` at line 66, the one step `uses: amannn/action-semantic-pull-request@66e72920af32222769c386d81f89656ebcb6d6d5 # v6.1.4` at line 75 and `scopes: ${{ inputs.scopes }}` at line 79, and `git grep -n checkout .github/workflows/pr-title.yml` prints nothing. The living spec states it: `openspec/specs/pr-title-scopes/spec.md:10` holds "Its job SHALL check out no file and SHALL ask for the permission `pull-requests: read` only."
- The answer `scopes` gives the list that the caller passes: `templates/repository/.github/workflows/pr-title.yml.jinja:12-13` sets `title_scopes` from `scopes.split(',')` plus `ci`, `deps`, `docs`, `main` and `spec`, and line 31 writes each into the input `scopes`. `copier.yml:79` is the question `scopes`, and its help names the label `scope/<scope>` and the title check.
- The template test runs on this checkout: `bash tests/test-repository-template.sh` printed `230 of 230 cases passed`, with Copier 9.19.1, yq v4.54.3, actionlint, yamllint and pre-commit on `PATH`.
- The plan is implementable as written: in a scratch copy of this checkout with the new header, the helper and the 4 cases applied, `bash tests/test-repository-template.sh` printed `234 of 234 cases passed`, and `yamllint --strict -c .yamllint.yaml` accepted the new header as the comment block of a YAML file.
- The case needs no new mechanism, because the script already reads files outside a render: line 214-215 reads `$root/.github/workflows/pr-title.yml` for the name of the title check, and line 582 runs `yq -e '.on | has("workflow_call")' "$root/$path"`.
- The copy `.github/labels.yml:3-5` holds the correct rule already: "The PR title check accepts the scopes that .github/workflows/pr-title-caller.yml lists, so add the scope of a new scope/* label there too. The list also holds main and spec, which need no label." `templates/README.md:184-187` asks the pull request that changes a rule of a template file for the same rule in its copy, and asks a second agent to compare the 2 files in one comment.
- No consumer sees a behavior change: the render's `yamllint --strict` check (line 146 of the script) and `copier update` are the only checks that read the comment, and the labels that the answer `scopes` gives stay the same, as the render cases of the script show.
- The first checks against the real system are `bash tests/test-repository-template.sh`, which must exit 0 with no line that starts `FAIL`, and `git grep -n -F 'The PR title check accepts the scope of' -- templates/`, which must print nothing.
- The change carries a spec delta and not `skip_specs: true`: `openspec validate 143-correct-the-labels-yml-comment-about --strict` printed `Change '143-correct-the-labels-yml-comment-about' is valid` and no other line with this delta, and it printed the line `[INFO] file: skip_specs is set in .openspec.yaml: change declares no spec-level behavior changes, zero deltas accepted` while `.openspec.yaml` held `skip_specs: true`. The plan check refuses a validation that prints an INFO line, and the acceptance criteria of the issue state 2 requirements, so the delta states them.

## Existing Tool Considered

The alternatives check of 2026-12-06 in the issue body records the verdict none and no tool: no open, maintained tool checks or syncs comments in template files, and the need is a header comment of a Copier template. Copier renders the template and `devops repos onboard` applies the labels; the change uses both unchanged. The change builds no code, so it has no build cost: the cost is the edit of 10 comment lines, 1 helper, 4 cases and 1 bullet of `templates/README.md`, and it adds no tool to keep. The change deletes no internal code and no test. The one text it removes is the sentence "The PR title check accepts the scope of each scope/* label of this file, and in every repository also ci, deps, docs, main and spec, with or without a label. The template writes the list of the check into .github/workflows/pr-title.yml from the same answers."

## Dependencies

None.
