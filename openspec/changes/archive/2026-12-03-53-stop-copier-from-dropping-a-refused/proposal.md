# Proposal

## Why

Copier 9.19.1 deletes a stored answer that a validator of `copier.yml` refuses and takes the default, so `copier recopy` and `copier update` exit 0 and remove content of a rendered repository. Issue #53.

## What Changes

- Add the guard of `scopes`, `scope_descriptions` and `extra_labels` to `templates/repository/.github/labels.yml.jinja`, of `code_owner` to `templates/repository/.github/CODEOWNERS.jinja`, and of `required_checks` to `templates/repository/github/repository.yaml.jinja`.
- Delete the five `validator` keys of `copier.yml`, so Copier keeps a stored answer and the render refuses it.
- Add the cases of a refused stored answer for `copier recopy`, the case of `copier update` for `required_checks`, the case of `copier copy` for each refused value, and the case of the accepted answers to `tests/test-repository-template.sh`.
- State the render refusal in the question table and the check list of `templates/README.md`.
- Add the requirement of a refused stored answer and the requirement of an accepted answer to `template-file-owners`, and change the scenario of the refused extra label.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `template-file-owners`: A stored answer that the render refuses stops the command, An accepted answer still renders, Copier refuses an extra label that it cannot render

## Impact

- Code: `copier.yml`, `templates/repository/.github/labels.yml.jinja`, `templates/repository/.github/CODEOWNERS.jinja`, `templates/repository/github/repository.yaml.jinja`
- Documents: `templates/README.md`
- Tests: `tests/test-repository-template.sh`

## Feasibility

- Premise of the issue, quoted word for word from the probes: "The path `copier.yml` is a file of the staging commit." and "The path `github/repository.yaml` is a file of the staging commit."
- The probes give word for word: "The path `.github/workflows/release.yml.jinja` is no file at the root of the staging commit. These files of the commit are candidates: `templates/repository/.github/workflows/release.yml.jinja`. No commit in the history deleted or renamed it." So the guard of the issue is `templates/repository/.github/workflows/release.yml.jinja`, not the path of the issue.
- The probes give word for word: "The path `.copier-answers.yml` is no file of the staging commit. Commit 25a4b90 2026-11-27 feat: move the workflows and template from infra (#3) deleted or renamed it." The stored answers are a render artifact, and no group changes that path.
- The probes give word for word: "The path `copier/_main.py` is no file of the staging commit. No commit in the history deleted or renamed it." The source of Copier 9.19.1 is outside this repository, so the quote of `Worker._ask` in the issue is the evidence for that behavior.
- `read_file` of `copier.yml` shows the five `validator` keys of the set at `copier.yml:80: validator: >-`, `copier.yml:92: validator: >-`, `copier.yml:104: validator: >-`, `copier.yml:125: validator: >-` and `copier.yml:156: validator: >-`, and the comment `copier.yml:59:# validator: Copier 9.19.1 discards a stored answer that a validator refuses and takes the default,`.
- The count of the set is 5, from `read_file` of `copier.yml`. The plan decides each member as restricted: its `validator` key goes away and its template file refuses the value. The answer `release_publish_permissions` holds no `validator` key and `templates/repository/.github/workflows/release.yml.jinja` refuses it already, so it is outside the set.
- The guard of the model: `templates/repository/.github/workflows/release.yml.jinja:37:{%- set refused = "The answer release_publish_permissions " %}` and `templates/repository/.github/workflows/release.yml.jinja:39:{{- publish_refused | mandatory(refused ~`; the filter `mandatory` stops the render of a refused value with that message.
- `read_file` of `templates/repository/.github/labels.yml.jinja` shows `templates/repository/.github/labels.yml.jinja:16:{%- set own_scopes = scopes.split(',') | map('trim') | reject('equalto', '')`, `templates/repository/.github/labels.yml.jinja:22: description: "{{ scope_descriptions[scope] | default(template_scopes[scope]` and `templates/repository/.github/labels.yml.jinja:36:{%- if extra_labels %}`; the guard of each of the three answers goes before these lines.
- `read_file` of `templates/repository/.github/CODEOWNERS.jinja` shows `templates/repository/.github/CODEOWNERS.jinja:4:* {{ code_owner }}`, the only line that uses the answer.
- `read_file` of `templates/repository/github/repository.yaml.jinja` shows `templates/repository/github/repository.yaml.jinja:81:{%- for check in ((required_checks.split(',') | map('trim') | reject('equalto', '') | list)`, the first line that uses the answer.
- `read_file` of `tests/test-repository-template.sh` shows the case of a refused stored answer at `tests/test-repository-template.sh:368:if copier recopy --quiet --skip-answered --defaults --overwrite --vcs-ref v1.1.0` with its message check at `tests/test-repository-template.sh:373:elif ! grep -q 'The answer release_publish_permissions'`; the new cases copy that form.
- `read_file` of `tests/test-repository-template.sh` shows the loops that expect the message of a question validator at `tests/test-repository-template.sh:553:for data in "scopes=Bad Scope" "scopes=api,main" "required_checks=K8s: lint"` and `tests/test-repository-template.sh:592:elif ! grep -q "Validation error for question 'extra_labels'"`; each loop gets the message of the template.
- `read_file` of `.github/workflows/ci.yml` shows the job `template` at `.github/workflows/ci.yml:352: template:`; its step runs the script at `.github/workflows/ci.yml:375:run: tests/test-repository-template.sh` in a container at `.github/workflows/ci.yml:359: container:`, and the gate job needs `template` at `.github/workflows/ci.yml:398: - template` and allows its skip at `.github/workflows/ci.yml:412:opentofu-script, k8s-config, k8s-script, template`. So a step of a job that the gate needs runs `copier`.
- The runner capabilities list `copier` as `NOT_IN_RUNNER`. The image tools list holds `bash`, `git`, `jq`, `actionlint` and `pre-commit`, and does not hold `copier`, `yq` or `yamllint`. The job pod has a read-only root, no container engine and no network, so the manual check runs in the devtools image of the job `template`.
- The first check that the implementation runs against the real system is `tests/test-repository-template.sh` from the repository root in the devtools image, with the command `tests/test-repository-template.sh`.
- Failure class: a failing case of `tests/test-repository-template.sh` is the class `test`, whose action is `repair`. The plan needs no container engine, no cluster token and no network.
- The plan calls `copier copy`, `copier update` and `copier recopy`; each needs a checkout of the template repository as a precondition and reaches no network and no service.
- The staged constant that the plan relies on: `copier.yml:12:_min_copier_version: "9.2.0"`, and the template runs with no `--trust`: `copier.yml:6:template has no _tasks and no _jinja_extensions`.
- The repository holds no `pyproject.toml`, from `list_files` of the root, so `uv run devops` cannot run here and each group proves its work with the manual check in the devtools image.
- The findings of the earlier review: the cases go first in the group that adds the guards, as AGENTS.md rule 3 asks, "Write the test before the code", and as the archived change does at `openspec/changes/archive/2026-12-01-48-publish-call/tasks.md:7:- [x] 1.1 Add the cases to`.
- The criterion `The template MUST render each answer that it accepts, as it does today.` gets the case `accepted answers still render` in group 1 and the added requirement `An accepted answer still renders` in the delta.
- `read_spec` of `template-file-owners` gives the requirement `Copier refuses an extra label that it cannot render`, whose scenario gives the message `Validation error for question 'extra_labels'`; the delta replaces that message with the message of the template.
- `read_file` of `templates/README.md` shows the row of the publish answer at `templates/README.md:29:The render fails for a value that is not such a mapping`, the row of the required checks at `templates/README.md:34:Copier refuses a name with a character other than a letter`, and the list of the checks of the test at `templates/README.md:282:the message of its validator,`; group 2 updates these texts.

## Existing Tool Considered

Copier 9.19.1 with the Jinja filter `mandatory`: a render that raises an error stops `copier copy`, `copier update` and `copier recopy`. Copier is open and maintained (MIT, last activity 2026-11-28). The change adopts it and deletes the five `validator` keys of `copier.yml`.

## Dependencies

None.
