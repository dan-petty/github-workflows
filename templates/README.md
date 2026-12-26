# Repository template

This folder holds the [Copier](https://copier.readthedocs.io/) template of a new repository of
dan-petty. `copier.yml` in the repository root holds the questions, and Copier renders only the
files of `templates/repository/` (`_subdirectory`). The consumer is the command
`devops repos onboard` of devops-cli (devops-cli#6773). It renders the template into each new
repository, opens the template pull request, and applies the settings baseline to the repository.

## Render a repository

```sh
copier copy --vcs-ref vX.Y.Z --data scopes=api,worker https://github.com/dan-petty/github-workflows.git <dir>
```

- `--vcs-ref vX.Y.Z` selects the release tag of this repository. Without it, Copier renders the
  newest tag.
- Use the HTTPS URL of the repository. Copier writes it into `_src_path` of `.copier-answers.yml`,
  and the copier manager of Renovate looks up the tags of that URL with the datasource `git-tags`.
  Renovate cannot read the short form `gh:dan-petty/github-workflows`.
- The template has no `_tasks` and no `_jinja_extensions`, so Copier runs it without `--trust`.
- `--defaults` gives the default answer of each question that `--data` does not give, with no
  prompt.

| Question | Default | Content |
| --- | --- | --- |
| `release_flow` | `false` | Make releases with release-please. With `false`, the repository gets no release workflow, no release-please files and no environment `release`. A private repository on the GitHub Free plan has no environments, and the key of the release App never goes into a repository secret (devops-cli#6773, decision D2). So the default is `false`, and the caller answers `true` for a repository with environments. |
| `release_type` | `simple` | The release type of release-please: `simple`, `python` or `node`. Only `simple` gets `version.txt`. A `python` or `node` repository holds its version in its `pyproject.toml` or `package.json`. Copier asks it only when `release_flow` is `true`. The first render writes it into `release-please-config.json`, which the repository then owns ("Owners"): to change the type later, change the answer and the file. |
| `release_publish_permissions` | `{}` | The permissions of the job that calls `.github/workflows/publish.yml` of the repository after a release ("Publish workflow"), as a YAML mapping of a permission to `read`, `write` or `none`, such as `{contents: write, packages: write}`. With `{}`, the release caller has no such job, and `.copier-answers.yml` holds no key of the answer. Copier asks it only when `release_flow` is `true`. The render fails for a value that is not such a mapping and for a name that is not lowercase words joined by `-`, also when `.copier-answers.yml` holds the value. |
| `scopes` | empty | The Conventional Commit scopes of the repository, separated by commas. Each scope gets a label `scope/<scope>`. The template always adds `ci`, `deps` and `docs`. The title check accepts any scope, so a scope needs no entry there. The render fails for a scope that is not a lowercase name and for the scope `main` of the release pull request, with a message that names the answer `scopes`, also when `.copier-answers.yml` holds the value. |
| `code_owner` | `@dan-petty` | The code owner of each file in `.github/CODEOWNERS`. The render fails for a value that is not a GitHub user or team, such as `@dan-petty`, with a message that names the answer `code_owner`, also when `.copier-answers.yml` holds the value. |
| `scope_descriptions` | `{}` | The description of a `scope/<scope>` label, by scope, as a YAML mapping, such as `{api: "The HTTP API in api/"}`. A scope with no description gets "The area `<scope>` of this repository", and `ci`, `deps` and `docs` get the description of the template. The render fails for a scope that is not `ci`, `deps`, `docs` or a scope of `scopes`, and for a description that is not a text of 1 to 100 characters with no `"` or `\`, with a message that names the answer `scope_descriptions`, also when `.copier-answers.yml` holds the value. |
| `extra_labels` | `{}` | The labels of the repository that are not scopes, such as a label that a workflow of the repository applies, by name, each with its color and description, as a YAML mapping, such as `{needs-review: {color: "D93F0B", description: "A change that waits for a review"}}`. The template writes them into `.github/labels.yml` after its own labels, in the order of the answer. The render fails for a name of a label of the template in any case (`scope/*` comes from `scopes`, `autorelease:*` from release-please), one name twice with another letter case (GitHub ignores the letter case), a name that is not a text of 1 to 50 characters with no `"` or `\`, a label with a key other than `color` and `description`, a color that is not a text of six hexadecimal digits (write `"123456"` in quotes: with no quotes YAML reads a number), and a description that is not a text of 1 to 100 characters with no `"` or `\`, with a message that names the answer `extra_labels`, also when `.copier-answers.yml` holds the value. |
| `required_checks` | empty | The checks of the workflows of the repository that each pull request into `main` must pass, separated by commas, such as `K8s,Lint`. The ruleset `main` of `github/repository.yaml` requires each of them and the title check `PR title / Semantic PR title` of `.github/workflows/pr-title.yml`, from GitHub Actions (integration `15368`). The render fails for a name with a character other than a letter, a digit, a space or `._/()-`, with a message that names the answer `required_checks`, also when `.copier-answers.yml` holds the value. |
| `code_coverage` | `false` | Gate pull requests with a `code_coverage` rule in the ruleset `main` of `github/repository.yaml`, with `minimum_coverage: 80`. The default is `false`. Answer `true` for a repository that reports coverage. |
| `gitleaks_config` | empty | Optional gitleaks config file of the repository, relative to the repository root, such as `.gitleaks.toml`. With a value, `.github/workflows/private-data.yml` passes `gitleaks-config` to the reusable workflow. With empty, `.copier-answers.yml` holds no key of the answer. The render fails for an absolute path, a `..` segment or whitespace, with a message that names the answer `gitleaks_config`, also when `.copier-answers.yml` holds the value. |
| `pre_commit_workflow` | `true` | Render `.github/workflows/pre-commit.yml`. The default is `true`, and `.copier-answers.yml` holds no key of the answer at the default. Answer `false` for a repository whose own CI job already runs pre-commit in its language environment. |
| `private_data_workflow` | `true` | Render `.github/workflows/private-data.yml`. The default is `true`, and `.copier-answers.yml` holds no key of the answer at the default. Answer `false` for a private repository that intentionally holds private addresses, local hostnames or device paths. |
| `pages_workflow` | `false` | Render `.github/workflows/pages.yml`, which publishes the documentation of the repository on GitHub Pages. The default is `false`, and `.copier-answers.yml` holds no key of the answer at the default. |
| `pages_site_path` | empty | Optional folder of a finished static site, relative to the repository root, such as `site`. With a value, `.github/workflows/pages.yml` publishes this folder in place of the documentation, and starts when a file of the folder changes. The folder must hold an `index.html`. With empty, `.copier-answers.yml` holds no key of the answer. Copier asks it only when `pages_workflow` is `true`. The render fails for a value that is not a relative folder with segments of letters, digits, `.`, `_` and `-`, and for a segment `.` or `..`, with a message that names the answer `pages_site_path`, also when `.copier-answers.yml` holds the value. |
| `template_ref` | the tag that Copier renders | Copier does not ask it and does not write it into `.copier-answers.yml`. The default is `_commit`, the tag in the comment of each caller of a reusable workflow. The caller pins `_copier_conf.vcs_ref_hash`, the commit of that tag ("Files"). |

## Files

| File | Content |
| --- | --- |
| `.copier-answers.yml` | The answers, the tag `_commit` and the source `_src_path`. `copier update` and Renovate read it. |
| `.github/renovate.json` | Extends `github>dan-petty/github-workflows//renovate/base`, the shared preset of this repository ([renovate/README.md](../renovate/README.md)). The repository owns it after the first copy ("Owners"). |
| `.github/labels.yml` | The labels of the repository only: one gray `scope/<scope>` label for each scope, with its description of `scope_descriptions`, with the release flow the two `autorelease:` labels of release-please, and then each label of `extra_labels`. The workflow labels come from devops-cli. |
| `.github/CODEOWNERS` | `* <code_owner>`: GitHub asks the code owner to review each pull request. |
| `.github/workflows/labels.yml` | Calls the reusable workflow `dan-petty/github-workflows/.github/workflows/labels.yml@<sha> # <template_ref>` on each push to `main` that changes `.github/labels.yml` or this file, and on `workflow_dispatch`. It creates and updates each label of `.github/labels.yml` and deletes none. The job gets `contents: read` and `issues: write`. The input `runs-on` gets the repository variable `RUNNER`. |
| `.github/workflows/pre-commit.yml` | When `pre_commit_workflow` is `true`: calls the reusable workflow `dan-petty/github-workflows/.github/workflows/pre-commit.yml@<sha> # <template_ref>` on each pull request into `main`. It runs `pre-commit run --all-files` in the devtools image, so a person, an agent and CI run the same hooks. A newer run of the same pull request cancels the older one. The job gets `contents: read`. The input `runs-on` gets the repository variable `RUNNER`: with no variable, the check runs on `ubuntu-26.04`. |
| `.github/workflows/private-data.yml` | When `private_data_workflow` is `true`: calls the reusable workflow `dan-petty/github-workflows/.github/workflows/private-data.yml@<sha> # <template_ref>` on each pull request into `main`. It scans the files and the commits of the pull request (`base..head`) for private data. A newer run of the same pull request cancels the older one. The job gets `contents: read`. The input `runs-on` gets the repository variable `RUNNER`: with no variable, the check runs on `ubuntu-26.04` inside the devtools container (`container: ${{ vars.RUNNER == '' }}`). With `gitleaks_config`, the call passes `gitleaks-config`. |
| `.github/workflows/pages.yml` | When `pages_workflow` is `true`: calls the reusable workflow `dan-petty/github-workflows/.github/workflows/pages.yml@<sha> # <template_ref>` with `deploy: true` on each push to `main` that changes a document (`README.md`, `ARCHITECTURE.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CHANGELOG.md` or a file of `docs/`) or this file, and on `workflow_dispatch`. It builds the documentation site and publishes it on GitHub Pages. With `pages_site_path`, the call passes `site-path`, and a change of a file of that folder starts it in place of a change of a document. The job gets `contents: read`, `pages: write` and `id-token: write`. The input `runs-on` gets the repository variable `RUNNER`. |
| `.github/workflows/pr-title.yml` | Calls the reusable workflow `dan-petty/github-workflows/.github/workflows/pr-title.yml@<sha> # <template_ref>`, which checks the pull request title. `<sha>` is the commit that Copier renders (`_copier_conf.vcs_ref_hash`), the commit of the tag `<template_ref>`. The job runs `cz check` of commitizen, which accepts the conventional types and any scope, so the call passes no scopes. The job gets `contents: read`, to check out the repository. The input `runs-on` gets the repository variable `RUNNER`: with no variable, the check runs on `ubuntu-26.04`. |
| `.github/workflows/release.yml` | With the release flow: calls the reusable workflow `dan-petty/github-workflows/.github/workflows/release.yml@<sha> # <template_ref>` on each push to `main`. It gives the job token no permission and passes the secret `RELEASE_APP_PRIVATE_KEY` by name, with no `secrets: inherit`. The job of the reusable workflow runs in the environment `release`, which holds the credentials of the release App, and gets the value of the secret of the environment. With the answer `release_publish_permissions`, a second job `publish` calls `.github/workflows/publish.yml` of the repository, which the template does not render ("Publish workflow"). A job `advisories` calls the reusable workflow `advisories.yml`, which publishes the draft repository advisories that the release makes due. It needs `release`, and `publish` when the caller has it, runs only in a run that created a release (with a job `publish`, only when that job succeeded), and passes the secret `RELEASE_APP_PRIVATE_KEY` by name. The job needs the permission "Repository security advisories: Read and write" on the release App ([README.md](../README.md#advisoriesyml)). |
| `release-please-config.json`, `.release-please-manifest.json` | With the release flow: the release type, the tag `vX.Y.Z` and the first release `v0.1.0`. The repository owns both files after the first copy ("Owners"). |
| `version.txt` | With the release type `simple`: the version that release-please writes. |
| `.gitignore` | The folders that the tools of a repository write: `.data/` for the files of agents and `.venv/` for the Python environment, each on a line of its own, so `git status --short` lists no path under `.data/`. The repository owns it after the first copy ("Owners"): it adds its own entries, and `copier update` keeps them. |
| `.pre-commit-config.yaml` | The hooks of `pre-commit-hooks`: no commit on `main`, the syntax of the YAML, JSON and TOML files, no private key, no large file, no conflict marker, no file name that differs only in letter case, no broken symlink, a shebang in each executable script and an executable bit on each script with a shebang, and LF line endings with no trailing whitespace. It adds the hook `private-data-guard` of this repository, at the commit that Copier renders (`rev: <sha> # frozen: <template_ref>`), as the secret scan with the shared rules, and the hooks `commitizen` (`commit-msg`) and `commitizen-branch` (`pre-push`), which refuse a message that is not a Conventional Commit of at most 72 characters in the first line. `minimum_pre_commit_version` is `4.4.0`, which `private-data-guard` needs, and `default_install_hook_types` lists `pre-commit`, `commit-msg` and `pre-push`, so one `pre-commit install` writes each hook. The template renders no commitizen configuration: `cz` reads the configuration file of the repository, such as `[tool.commitizen]` in `pyproject.toml`, or uses its defaults. The repository owns the file after the first copy ("Owners"), so `copier update` keeps its own hooks. Renovate updates `rev` in the file. |
| `github/repository.yaml` | The settings baseline ("Settings baseline"). |
| `openspec/config.yaml` | The OpenSpec config, with the schema `spec-driven`. The file tells devops-cli that the repository plans each roadmap item as an OpenSpec change. Its rules are those of the jobs of devops-cli, and its context holds no fact of the repository. An agent writes the first line, which tells what the repository makes, from README.md in at most 300 characters. A second agent in a separate session compares the line with README.md in one comment; after 1 failed retry the first agent stops and comments the evidence. |
| `openspec/specs/.gitkeep`, `openspec/changes/archive/.gitkeep` | Empty files that keep the folders of the specs and of the archived changes, as `openspec init` writes them. Git keeps no empty folder, and the OpenSpec row of `devops repos onboard` reads `openspec/specs/` on the default branch. |
| `.devops/project.toml` | The project profile of devops-cli, with no key: a new repository has no fact that the detection of devops-cli does not find. devops-cli owns its keys. |

A file that only one repository needs stays in that repository.

## Publish workflow

A repository that publishes files after a release, such as packages or images, keeps the jobs that
publish them in its own `.github/workflows/publish.yml`, and gives the answer
`release_publish_permissions`:

```sh
copier update --skip-answered --defaults \
  --data 'release_publish_permissions={contents: write, packages: write}'
```

The rendered `.github/workflows/release.yml` then holds the job `publish`. It needs the job
`release`, and calls the workflow only when `release_created` is `true`. Its condition also holds
`!cancelled()`, so it calls the workflow when the job `release` fails after it creates the release,
such as at the next release pull request: no later run reports that release. `release_created` is
the release of the root package `.`, so a `release-please-config.json` with no such package never
runs `publish`. The workflow declares both inputs of the call:

```yaml
name: Publish

on:
  workflow_call:
    inputs:
      tag-name:
        description: The tag of the release, such as v1.2.3.
        required: true
        type: string
      sha:
        description: The commit of the release.
        required: true
        type: string

permissions: {}

jobs:
  assets:
    name: Assets
    runs-on: ubuntu-26.04
    timeout-minutes: 10
    permissions:
      contents: write # Attach the files to the release.
    steps:
      - name: Check out the commit of the release
        uses: actions/checkout@<sha> # vX.Y.Z
        with:
          ref: ${{ inputs.sha }}
          persist-credentials: false
```

- **One pull request.** Add `publish.yml` and the answer together. When the file is missing or does
  not declare both inputs, GitHub refuses each run of `release.yml` before it starts a job, so
  release-please does not run either. Only a push to `main` runs `release.yml`, so run
  [actionlint](https://github.com/rhysd/actionlint) in the git repository before the merge: it
  reports both faults.
- **Permissions.** Give each permission that `publish.yml`, a job of it, or a workflow that it calls
  asks for. A called workflow cannot raise the permissions of its caller
  ([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#access-and-permissions-for-nested-workflows)).
  When the answer is too small, GitHub refuses the run before it starts a job, also when the run
  would skip `publish` ([actions/runner#4151](https://github.com/actions/runner/issues/4151)), and
  actionlint does not report it.
- **Secrets.** The call passes no secret, so a job of `publish.yml` gets the job token, and OIDC
  with `id-token: write`. A secret of the repository or of an environment is empty in it
  ([GitHub docs](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows#using-inputs-and-secrets-in-a-reusable-workflow)).
- **Commit.** GitHub reads `publish.yml` from the commit of the run
  ([GitHub docs](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows#calling-a-reusable-workflow)),
  which can be newer than the release. Thus each job checks out `inputs.sha`. The `env` of the
  caller does not reach the workflow.
- **Concurrency.** The run holds the concurrency group `release` until `publish.yml` ends. So
  neither `publish.yml` nor a job of it sets this group: GitHub detects a deadlock and cancels the
  call ([README.md](../README.md#call-the-reusable-workflows)).
- **Checks.** GitHub names the check of a job `Publish / <job name>`, and `Publish` when the run
  skips the call.
- **Rerun.** To repeat a failed publication, use "Re-run failed jobs", which keeps the outputs of
  the release job
  ([GitHub docs](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/re-run-workflows-and-jobs)).
  When the job `release` also failed, do not start there: "Re-run failed jobs" then runs
  release-please again, which finds no new release, so the run skips `publish`. Re-run each failed
  job of `publish.yml` alone instead: it keeps the outputs of the failed job `release`. "Re-run all
  jobs" also skips `publish`.
- **A release with no report.** release-please reports a release only after it also comments on the
  release pull request and changes its label. When one of these steps fails, the release exists and
  the run skips `publish`. A person then completes the publication.

## Owners

Each file has one owner (#225), so `copier update` has no second change to merge:

- The template owns each file of the table above, except the files of the next item. `copier
  update` and `copier recopy` write it again from the answers of `.copier-answers.yml`. Change such
  a file in the template, or change an answer with `copier update --data <question>=<answer>`:
  a scope in `scopes`, its label description in `scope_descriptions`, a label that is not a scope
  in `extra_labels`, a required check in `required_checks`. Renovate leaves the pins of the
  callers `.github/workflows/labels.yml`, `.github/workflows/pages.yml`, `.github/workflows/pre-commit.yml`,
  `.github/workflows/pr-title.yml`, `.github/workflows/private-data.yml` and
  `.github/workflows/release.yml` to the copier update
  (a package rule of [renovate/base.json](../renovate/base.json)).
- The repository owns the files of `_skip_if_exists` of `copier.yml` after the first copy:
  `.github/renovate.json`, `.gitignore`, `.pre-commit-config.yaml`, `.devops/project.toml` and
  `release-please-config.json` hold its own rules, such as the keys `draft` and
  `force-tag-creation` of release-please, and release-please writes `version.txt` and
  `.release-please-manifest.json`. Copier writes such a file only when the repository does not hold
  it, also on `copier update` and `copier recopy --overwrite` (Copier 9.19.1).

A repository with changed template files re-adopts the template once, with the answers that keep
its content:

```sh
copier recopy --skip-answered --defaults --overwrite --vcs-ref vX.Y.Z --data-file answers.yml .
```

`answers.yml` holds `scopes`, `scope_descriptions`, `extra_labels` and `required_checks` with the
values of the labels and the required checks of the repository. When a repository has a publish
workflow and its `.copier-answers.yml` holds no `release_publish_permissions`, `answers.yml` gives
it too, else the recopy renders no call of the workflow ("Publish workflow"). For example, a
repository with the label `needs-review` of its own workflow keeps it with:

```yaml
extra_labels:
  needs-review:
    color: "D93F0B"
    description: "A change that waits for a review"
```

`copier recopy` renders the tag over the repository with no 3-way merge, so the result has no
conflict. It keeps each file of `_skip_if_exists`. Then Renovate gives each new release with
`copier update`.

This repository is the template source, not a render of it: it has no `.copier-answers.yml`. An
agent keeps its own copies of the template files by pull request, not Copier: `openspec/config.yaml`,
`.github/labels.yml` and `github/repository.yaml`. The pull request that changes a rule of a template
file changes the same rule in its copy. A second agent in a separate session compares the 2 files in
one comment; after 1 failed retry the first agent stops and comments the evidence. The callers of
this repository call the workflows of the same commit (README.md, "Releases").

## Settings baseline

`github/repository.yaml` holds the settings of the repository on GitHub. `devops repos onboard`
applies it, and `devops repos onboard --all --plan` shows each difference. Each key is the request
body of one endpoint of the GitHub REST API, with the field names of that body:

| Key | Endpoint | Baseline |
| --- | --- | --- |
| `private_vulnerability_reporting` | `PUT` or `DELETE /repos/{owner}/{repo}/private-vulnerability-reporting` | On. |
| `immutable_releases` | `PUT` or `DELETE /repos/{owner}/{repo}/immutable-releases` | On: nobody can move or delete the tag of a published release. |
| `code_scanning_default_setup` | `PATCH /repos/{owner}/{repo}/code-scanning/default-setup` | CodeQL default setup, with the languages that GitHub finds. |
| `rulesets` | `POST /repos/{owner}/{repo}/rulesets`, or `PUT` on the ruleset of the same name | The ruleset `main` on the default branch: no delete, no force push, a pull request with squash only, the CodeQL and Code Quality results, with `code_coverage=true` the `code_coverage` rule (`minimum_coverage: 80`), and the required checks: each check of `required_checks` and the title check `PR title / Semantic PR title`, from GitHub Actions (integration `15368`). The command also adds each check that reported on the template pull request (devops-cli#6773, decision D3). |

The OpenTofu module of dan-petty/infra owns the other settings of the repository: the merge methods,
secret scanning, the alerts of a vulnerable dependency, the permissions of the job token and the
environments. Its provider resources and the variable types of the module hold their field names
and validate their values, so the file holds no copy of those bodies and has no schema. The file
holds only the settings that the provider has no resource for, and the rulesets.

## Releases and updates

The template and the reusable workflows have one release: each release tag `vX.Y.Z` of this
repository is a release of both (README.md, "Releases"). The copier manager of Renovate reads
`_commit` of `.copier-answers.yml` in each rendered repository, and proposes the newest tag of this
repository. Its pull request runs `copier update --skip-answered --defaults`, which renders the new
tag with the answers of the file, so the callers of the reusable workflows also get the commit of
the new tag, with the new tag in the comment. This repository holds only the workflows, the
template and their checks, so each release changes a workflow, a script of a workflow or a template
file. A change of a test or a document only gives no release (README.md, "Releases").

The copier update has one branch in each repository: a package rule of `renovate/base.json` of
this repository sets `separateMajorMinor: false` and `separateMinorPatch: false` for the copier
manager, so Renovate proposes only the newest tag, never a patch and a minor update in two branches
that change the same files. The copier update also has a branch of its own, out of the group
`infra` of `renovate/k8s.json` (dan-petty/infra#216): `copier update` runs only
on a clean branch.

A change that a rendered repository cannot take with `copier update` and its answers is a breaking
change: for example, a question with no default, or a question with a new name. Write it with `!`
after the type, so the release gets the next major version, or before `v1.0.0` the next minor
version (README.md, "Releases").

## Test

`tests/test-repository-template.sh` (CI job "Repository template") renders the template with
`copier copy --defaults --vcs-ref HEAD` and no `--trust` into a temporary folder, with each answer
set: the default answers (no release flow), and the release flow with each release type and two
scopes. `--vcs-ref HEAD` renders the working tree, also the changes that are not committed. Then it
checks the rendered files:

- the set of files of the answer set, and no file with the suffix `.jinja`,
- the header comment of the labels template: the answer `scopes`, the labels `scope/*` and that the
  PR title check reads no labels file and takes no list of scopes,
- `actionlint` on the workflows, `yamllint --strict` with `.yamllint.yaml` on each YAML file,
  `tomllib` on `.devops/project.toml`, `pre-commit validate-config` on `.pre-commit-config.yaml`,
  the schema `spec-driven` of `openspec/config.yaml`, and the empty `.gitkeep` files of
  `openspec/specs/` and `openspec/changes/archive/`,
- the hooks of `.pre-commit-config.yaml` in a git repository of the render: `pre-commit run
  --all-files` passes, one `pre-commit install` writes the hooks `pre-commit`, `commit-msg` and
  `pre-push`, a commit message with no type and one of 73 characters fail the `commit-msg` hook, a
  scoped breaking change passes, and a push of a bad commit fails the `pre-push` hook. The hook
  repository of this repository is the local checkout, because the commit of the render is not on
  GitHub yet,
- `check-jsonschema` on `release-please-config.json` and `.release-please-manifest.json` of each
  release type. The schema URL of the config is its `$schema` key, and the URL of the manifest is
  that URL with `manifest.json` for `config.json`. A `release-type` of `5` must fail
  the check with a schema error for that key (a schema that the check cannot fetch does not count),
- the answers in the files: the scope labels, the release type, the keys of the settings baseline, the
  secret that the release caller passes by name, the code owner, the description of each scope
  label, each label of `extra_labels` with its color and description after the labels of the
  template (also in `.copier-answers.yml`), and the required checks: each check of
  `required_checks` and the title check, which is the name of the job of the caller and the name
  of the job of `pr-title.yml` of this repository,
- the publish call: with no answer `release_publish_permissions`, the release caller has no job
  `publish` and `.copier-answers.yml` no key of the answer. With the answer, the whole job, with its
  condition, permissions and inputs and with no secret, and the answer in `.copier-answers.yml`.
  actionlint checks the inputs against a `publish.yml` of a git repository, zizmor reports nothing,
  and the reusable release workflow of this repository declares each output that the caller reads,
- that a `copier update` which adds the answer, and then the update to the next tag, keep the job
  `publish` and its permissions,
- each caller of a reusable workflow of `dan-petty/github-workflows`: a commit SHA of 40
  characters, with the tag (`template_ref`, else `_commit`) in a comment, and no bare tag, and no
  caller of a workflow of `dan-petty/infra`,
- that `copier update --vcs-ref=:current:` with a new scope writes the scope label and keeps the
  pin of each caller,
- the title check: the step of `pr-title.yml` accepts `feat(api)!: add the endpoint` and refuses a
  title with no type and a title of 73 characters, and the title caller passes no scopes,
- a render of a lightweight tag of a git repository that holds the template: each caller pins
  `git rev-parse <tag>^{commit}`. Then the repository writes its own content into each file of
  `_skip_if_exists`, and the next tag changes each file of the template. `copier update
  --skip-answered --defaults` (as Renovate runs it), and `copier recopy --overwrite` over a copy
  with changed template files and callers that Renovate moved, give no conflict, keep each file of
  `_skip_if_exists`, and give each other file the render of the next tag ("Owners"),
- that a render of a template folder with no git fails with the message "Copier gives no commit of
  the template", so no caller gets `@None`,
- that this repository holds each workflow that a caller calls as a reusable workflow
  (`on: workflow_call`), with each secret that the release caller passes. A release tag then holds
  each workflow that the repositories rendered at that tag call,
- that `copier copy` fails at the render for a scope that is not a lowercase name, the scope `main`,
  a code owner that is not a GitHub user or team, a check name that is not plain YAML text, a
  description of an unknown scope, a description that is not a text of 1 to 100 characters with no
  `"` or `\`, and each extra label of the rules of `extra_labels` ("Render a repository"), with the
  message of the template, which names the answer,
- that `copier recopy --skip-answered --defaults --overwrite` stops for a stored answer of each of
  `scopes`, `code_owner`, `scope_descriptions`, `extra_labels` and `required_checks` that the render
  refuses, with the message of the template, which names the answer, and keeps the content of the
  render, and that the accepted answers still render,
- that `copier update --skip-answered --defaults` stops for a stored answer `required_checks` that
  the release refuses, with the message of the template, which names the answer, and keeps the
  content of the render,
- that the render fails with the message of the release caller for publish permissions that are not
  a mapping, a name that is not a permission name, and an access other than `read`, `write` or
  `none`, and that `copier recopy` fails for such a stored answer,
- the Pages caller: with `pages_workflow` it starts on the documents and passes no `site-path`, and
  with `pages_site_path` it passes the folder and starts on its files and on no document,
- that the render fails for a value of `gitleaks_config` or `pages_site_path` that is not a plain
  relative path, with the message of the template, which names the answer, and that `copier recopy`
  fails for such a stored answer.

```sh
tests/test-repository-template.sh
```

Run it in the devtools image ([README.md](../README.md), "Tools"). The test checks no Renovate config
of a render, because the image holds no Renovate config validator.
