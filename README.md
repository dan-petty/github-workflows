# github-workflows

Reusable GitHub Actions workflows, and a template that gives each new repository the same checks.
They're for repositories with infrastructure code, container images or Python projects.

You can use as much as you need:

- **One workflow:** call it from your own repository, as the example below shows.
- **The template:** render it once with [Copier](https://copier.readthedocs.io/), and it sets up the
  common workflows for you.
- **The Renovate presets:** extend the shared settings for dependency updates
  ([`renovate/`](renovate/README.md)).

Each release has a version tag that covers all of it, so you can pin one and move up when you're
ready.

Built by [Daniel Petty](https://danielpetty.com), who takes on consulting work in Kubernetes, CI/CD
and DevSecOps.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/parts-dark.png">
  <img src="docs/assets/parts-light.png" width="1200" height="630" alt="The Copier template writes the common caller workflows of your repository, and each caller starts a shared workflow at a pinned commit">
</picture>

_Figure 1. How the parts work together. The Copier template writes the common caller workflows of
your repository. Of the workflows in the picture, it can write the callers of `release.yml` and
`pages.yml`, and you add the others. Each caller starts a shared workflow at a pinned commit, and the
table below has all of them. The dotted line is a step beside that flow: Renovate proposes the next
release._

## Workflows

| Workflow | What it does |
| --- | --- |
| [`k8s-validate.yml`](#k8s-validateyml) | Renders Kustomize roots and Helm charts, then runs kubeconform, kube-linter, `trivy config`, helm-unittest and the Prometheus rule checks |
| [`opentofu.yml`](#opentofuyml) | Checks OpenTofu code: format, tflint, `trivy config` and `tofu validate` |
| [`ansible.yml`](#ansibleyml) | Runs ansible-lint or the make targets of the caller, builds a collection and runs a test script |
| [`image.yml`](#imageyml) | Builds, smoke tests and scans container images with Trivy, and uploads the results to code scanning |
| [`trivy-db.yml`](#trivy-dbyml) | Keeps a copy of the Trivy databases in the Actions cache, so the scans of pull requests download none |
| [`lint.yml`](#lintyml) | Lints workflows, shell scripts, YAML files and the Renovate config, with zizmor for workflow security |
| [`private-data.yml`](#private-datayml) | Scans for secrets and private data with gitleaks |
| [`pre-commit.yml`](#pre-commityml) | Runs the pre-commit hooks of the caller on each file |
| [`pr-title.yml`](#pr-titleyml) | Checks that the title of a pull request is a Conventional Commit |
| [`changes.yml`](#changesyml) | Finds which path filters a change matches, so that later jobs run only when needed |
| [`release.yml`](#releaseyml) | Makes releases with release-please and the token of a GitHub App that the caller supplies |
| [`python-dist.yml`](#python-distyml) | Builds a wheel and an sdist, attests them and uploads them to a release |
| [`advisories.yml`](#advisoriesyml) | Publishes the draft security advisories that a release makes due |
| [`pages.yml`](#pagesyml) | Builds a documentation site or a static site, and deploys it to GitHub Pages |
| [`generated-files.yml`](#generated-filesyml) | Builds the files of a folder with a make target and commits them to a pull request with the token of a GitHub App that the caller supplies |
| [`labels.yml`](#labelsyml) | Creates and updates the labels of a repository from a file |
| [`issue-from-file.yml`](#issue-from-fileyml) | Creates an issue from a Markdown file, for work that a schedule brings back |
| [`rerun-transient.yml`](#rerun-transientyml) | Runs the failed jobs of a pull request or of a push to the default branch again, one time, when the cause is temporary, such as a registry that did not answer |
| [`ghcr-retention.yml`](#ghcr-retentionyml) | Deletes the old container package versions that the inputs select from GitHub Container Registry |

A minimal call:

```yaml
permissions: {}

jobs:
  lint:
    permissions:
      contents: read
    uses: dan-petty/github-workflows/.github/workflows/lint.yml@<sha> # vX.Y.Z
```

`<sha>` is the commit of a release tag ("Pin a release"). The section of each workflow gives its
inputs and the permissions that it needs.

## Layout

| Path | Content |
| --- | --- |
| `.github/workflows/` | The reusable workflows ("Workflows"), CI (`ci.yml`), and the callers of this repository: the image check (`image-caller.yml`), the label sync (`labels-caller.yml`), the documentation site (`pages-caller.yml`), the title check (`pr-title-caller.yml`), the releases (`release-caller.yml`) and the new attempt after a temporary failure (`rerun-transient-caller.yml`). |
| `docs/assets/` | The picture of this page. `parts.mmd` is its text ([how to draw it again](https://github.com/dan-petty/devops-cli/blob/main/docs/DESIGN.md#make-a-picture)). |
| `scripts/` | The scripts that the reusable workflows `advisories.yml` (`publish-advisories.sh`), `image.yml` (`image-check.sh`), `k8s-validate.yml` (`k8s-validate.sh` and `run-checks.sh`), `opentofu.yml` (`opentofu-check.sh`), `private-data.yml` (`private-data-scan.sh`), `rerun-transient.yml` (`rerun-transient.sh`) and `trivy-db.yml` (`trivy-db.sh`) run. |
| `.kube-linter.yaml` | The shared kube-linter config of `k8s-validate.yml`. |
| `.gitleaks.toml` | The shared rules of the private-data guard ("Private-data guard"). |
| `.pre-commit-hooks.yaml` | The pre-commit hook of the private-data guard ("Pre-commit hooks"). |
| `renovate/` | The shared Renovate presets (`base.json`, `k8s.json`) that other repositories extend ([renovate/README.md](renovate/README.md)). |
| `copier.yml`, `templates/` | The Copier template of a new repository (`templates/repository/`, [templates/README.md](templates/README.md)). |
| `tests/` | The test of each script, of the steps and the output of `changes.yml` and of the template. `tests/fixtures/` holds the lists of draft advisories of `tests/test-publish-advisories.sh`, the Kustomize root, the Helm chart and the repository checks that CI gives to `k8s-validate.yml`, the Ansible collection that CI gives to `ansible.yml`, the OpenTofu module that CI gives to `opentofu.yml`, and the two image targets that `image-caller.yml` gives to `image.yml`. |
| `openspec/` | The specs of the workflows and of the template, and the archived changes. |

## Pin a release

A repository pins this repository at a release tag `vX.Y.Z`, never at `main`. A caller of a
reusable workflow pins `<sha>`, the commit of the tag (`git rev-parse vX.Y.Z^{commit}`), with the
tag in a comment: the github-actions manager of Renovate writes this form for a digest pin, and a
repository with a supply-chain rule refuses a bare tag. The commit of the tag is the digest that
Renovate reads, also for an annotated tag.

| Form | Pin |
| --- | --- |
| Reusable workflow | `uses: dan-petty/github-workflows/.github/workflows/<workflow>.yml@<sha> # vX.Y.Z` |
| Copier template | `copier copy --vcs-ref vX.Y.Z https://github.com/dan-petty/github-workflows.git <dir>`, which writes `_commit: vX.Y.Z` into `.copier-answers.yml` ([templates/README.md](templates/README.md)) |

Each pin has one owner. The template renders the callers `.github/workflows/labels.yml`,
`.github/workflows/pages.yml`, `.github/workflows/pr-title.yml`, `.github/workflows/pre-commit.yml`,
`.github/workflows/private-data.yml` and `.github/workflows/release.yml` of a repository at the commit
of the tag that it renders, so the copier update of the template moves these pins, and Renovate leaves
them alone (a package rule of the `renovate/base.json` preset of this repository). Renovate moves each
other pin, such as a caller of `k8s-validate.yml`.

## Releases

[release-please](https://github.com/googleapis/release-please-action) makes each release. On each
push to `main`, `.github/workflows/release-caller.yml` calls the reusable workflow `release.yml` of
the same commit ("Call the reusable workflows"), which opens or updates one release pull request.
It holds the next version in `version.txt` and `.release-please-manifest.json`, and the new entry
of `CHANGELOG.md`. The workflow turns on auto-merge and requests review (`dan-petty` by default) on
the release pull request, and GitHub merges it when its required checks pass. A release pull request
with the label `hold-release` gets no auto-merge ("`release.yml`"); a person can also merge it. The
next run of release-please creates the tag `vX.Y.Z` and its GitHub release. With the repository
setting *immutable releases*, nobody can move or delete a published tag, so a pin always gets the
same content.

The tags are root tags `vX.Y.Z` (`include-component-in-tag: false` of
`release-please-config.json`). Copier sorts the tags of a template with PEP 440, and the copier
manager of Renovate compares them with the versioning `pep440`, so a tag with a component prefix
such as `template-v1.2.3` does not work for either.

release-please reads the type of each commit on `main` since the last release. The largest change
gives the next version. The squash commit of a pull request gets the title of the pull request, so
write the title as a Conventional Commit. `.github/workflows/pr-title-caller.yml` calls the
reusable workflow `pr-title.yml` of the same commit, which checks the title of each pull request:

| Commit | Next version |
| --- | --- |
| The first release | `v0.1.0` (`initial-version` of `release-please-config.json`) |
| A breaking change: `!` after the type, or a `BREAKING CHANGE:` footer | Before `v1.0.0`, the next minor version (`bump-minor-pre-major` of `release-please-config.json`). From `v1.0.0`, the next major version, which Renovate opens as a separate pull request. |
| `feat` | The next minor version |
| `fix`, `perf` or `revert` | The next patch version |
| `build`, `chore`, `ci`, `docs`, `refactor`, `style` or `test` | No release of its own |

A change of a workflow input or of a template question that a caller must follow is a breaking
change. Before `v1.0.0`, Renovate reads its release as a minor update, so it comes in the same pull
request as any other release, and the caller must follow the change in that pull request. A change
of a document or of a test only is not a release: its type is `docs` or `test`.

The shared Renovate preset (`renovate/base.json`) gives an update the prefix `chore(deps)`, which makes
no release. A caller runs the actions and the devtools image of its release tag, so
`.github/renovate.json` gives each update of `.github/workflows/**`, `templates/` and
`.pre-commit-config.yaml` the prefix `fix(deps)`, which makes a patch release. Non-security
updates of `ghcr.io/dan-petty/devtools` batch weekly on Monday (aligned with Copier) so daily
image rebuilds do not trigger daily release cascades:

| Update of Renovate | Prefix | Branch |
| --- | --- | --- |
| An action or the devtools image (`container:`, a tag with its digest) in `.github/workflows/**` | `fix(deps)` | `renovate/*` |
| A pin in `templates/` or `.pre-commit-config.yaml` | `fix(deps)` | `renovate/*` |
| Each other update and lock file maintenance | `chore(deps)` | `renovate/*` |

Sharing `fix(deps)` and the standard `renovate/*` branch naming across `.github/workflows/**`,
`templates/` and `.pre-commit-config.yaml` keeps an action, container image or hook pin in one
pull request instead of splitting `ci.yml` or `.pre-commit-config.yaml` into a second `chore(deps)`
pull request. A security update also keeps `fix(deps)` from the shared preset.

The release App gives the token of the job, so the checks of `ci.yml` run on the release pull
request. A pull request that `GITHUB_TOKEN` opens starts no workflow. The job runs in the
environment `release`, which holds the variable `RELEASE_APP_CLIENT_ID` and the secret
`RELEASE_APP_PRIVATE_KEY` of the App. When one of them is missing, the job stops with an error that
names it.

This repository is the template source, not a render of it: it has no `.copier-answers.yml`, and
its callers call the workflows of the same commit with `uses: $/.github/workflows/<workflow>.yml`.
Thus it pins no release of itself, and a release opens no pull request in this repository.

## Call the reusable workflows

A repository calls a reusable workflow at the commit of a release tag ("Pin a release"). The job
that calls it gives the permissions that the called job needs: a called workflow can only reduce
them. Each job of `ansible.yml`, `generated-files.yml`, `k8s-validate.yml`, `lint.yml`, `opentofu.yml`
and `private-data.yml` runs in the devtools image (`container:`, a tag with its digest), which
holds the tools. So a caller gets the actions and the tool versions of its tag, and needs no
`mise.toml`, no `mise.lock` and no tool pin of its own. The check names stay the same.
A container job needs a Linux runner with Docker, or the container hooks of the runner scale set,
and a pull from `ghcr.io`.

This repository calls each workflow of its own commit, except `generated-files.yml`, `ghcr-retention.yml`, `issue-from-file.yml` and `python-dist.yml`, so its checks test them:
`ci.yml` calls `k8s-validate.yml` with the fixtures of `tests/fixtures/`, calls `private-data.yml`,
calls `changes.yml`, calls `lint.yml`, calls `ansible.yml` with the fixture of `tests/fixtures/ansible/` and calls
`opentofu.yml` with the fixture of `tests/fixtures/opentofu/`,
`image-caller.yml` calls `trivy-db.yml`, and then `image.yml` with the fixture of `tests/fixtures/image/`,
`labels-caller.yml` calls `labels.yml`, `pr-title-caller.yml` calls `pr-title.yml`,
`release-caller.yml` calls `release.yml` and `rerun-transient-caller.yml` calls `rerun-transient.yml`. The
workflow `lint.yml` runs [zizmor](https://docs.zizmor.sh/) over the workflows: each action has a
pin to a commit SHA, no job gets more permissions than it needs and no call passes
`secrets: inherit`. `.github/zizmor.yml` holds its settings.

`ansible.yml`, `changes.yml`, `generated-files.yml`, `ghcr-retention.yml`, `image.yml`, `issue-from-file.yml`, `k8s-validate.yml`, `labels.yml`, `lint.yml`, `opentofu.yml`, `pages.yml`, `pr-title.yml`, `pre-commit.yml`, `private-data.yml`, `python-dist.yml`, `rerun-transient.yml` and `trivy-db.yml` take the input
`runs-on`, the runner label of the called job.
Empty, the default, selects the GitHub-hosted runner `ubuntu-26.04`. A `workflow_call` input is a
boolean, a number or a string, so the input names one label, such as the name of a runner scale set.
A caller with the runner name in the variable `RUNNER` passes `runs-on: ${{ vars.RUNNER }}`: when
the variable is not set, the value is empty
([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/contexts#vars-context)).
The callers of `pr-title.yml`, `pre-commit.yml` and `private-data.yml` that the repository template renders pass this value.
The called job can use a self-hosted runner of the caller only when the caller and this repository
have the same owner
([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#how-reusable-workflows-use-runners)).

`ansible.yml`, `generated-files.yml`, `k8s-validate.yml`, `opentofu.yml`, `pages.yml`, `pr-title.yml`,
`pre-commit.yml` and `private-data.yml` take the boolean input `container`. It is `true` by default, which runs the job in the
devtools image, as a container on the runner. A caller whose runner is already that image, such as
the pod of a runner scale set, passes `container: false`: that runner has no container support, so the
job runs on it directly with the tools of its image. A caller with the runner name in the variable `RUNNER`
passes `container: ${{ vars.RUNNER == '' }}`, so the GitHub-hosted runner keeps the container.

`release.yml` sets the concurrency of its job, with a group that starts with `github-workflows-`. A
caller needs no concurrency group. When it sets one, the group must not start with
`github-workflows-`: the same group in a caller and a called workflow can cancel the caller
([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#supported-keywords-for-jobs-that-call-a-reusable-workflow)).

`pr-title.yml` sets no concurrency group, and a caller of it sets none. GitHub cancels a run of a
group when a newer run replaces it
([GitHub docs](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)).
The cancelled check run stays on the head commit, and Renovate then does not merge the pull request.
With no group, each event of a pull request gets a complete run, and each run reads the title of its
own event.

A CI workflow that runs on pull requests and on pushes to `main` sets its own `concurrency`
block: a reusable workflow cannot give it, because the block belongs to the workflow of the
caller. `ci.yml` of this repository uses this form, and each CI workflow of a repository uses it too:

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
```

A new run of a pull request cancels the older run of the same pull request, because both runs
have the group of the pull request number. A push run gets its own group, because `github.run_id`
is unique to each run, so a newer push does not cancel an older run and each push run completes.
A push run must complete: a later push run can skip the checks that an earlier run did not finish.
A manual run has no pull request, so it also gets its own group.
Do not use one group for each ref with `cancel-in-progress: true`: a newer push to `main` then
cancels the run of the older push.

A workflow whose tag, scheduled or manual runs change one resource of a ref needs another group.
An example is `image.yml` of dan-petty/devtools, which publishes an image. This workflow sets
one group for the ref and never cancels a running publish:

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: false
```

### `changes.yml`

`.github/workflows/changes.yml` (`on: workflow_call`) is the path filter of a repository. Its job
`Changes` runs [dorny/paths-filter](https://github.com/dorny/paths-filter) on the filters of the
caller and gives one JSON object that maps the name of each filter to `true` or `false`. A later job
of the caller runs only when its filter is `true`. The workflow reads the changed files of each event
in one way, so no caller repeats a condition for the event:

| Event | Source of the changed files | Result |
| --- | --- | --- |
| `pull_request`, `pull_request_target` | The REST API. The job checks out nothing. | The filters that match a file of the pull request. |
| `push`, `merge_group` | git, in a checkout with the history of the input `fetch-depth`. | The filters that match a file between the commits of the event. |
| Each other event, such as `workflow_dispatch` and `schedule` | None: the event has no base to compare with. | Each filter is `true`. |

With `all-when-not-pull-request: true`, a push and a merge group give each filter as `true`, with no
comparison, as the other events do. The commits of a push must be inside `fetch-depth`: a push of
more commits fails the job, as it fails the checkout and the action in a job of the caller.

A push of a tag has no base either, so each filter is `true`. The calling job has no condition: a
skipped job gives an empty output, and `fromJSON('')` is an error. The REST API lists at most 3000
files of a pull request, and a push whose `before` commit is not in the history (a force-push) fails
the job.

The calling job grants `contents: read` and `pull-requests: read`. A called workflow cannot raise
the permissions of its caller, so a call with no grant under `permissions: {}` fails at startup. The
job runs `jq`, which each GitHub-hosted runner holds. A self-hosted runner needs `jq`, git, and
Node.js for the action.

```yaml
on:
  pull_request:
  push:
    branches:
      - main
  workflow_dispatch:

permissions: {}

jobs:
  changes:
    name: Changes
    uses: dan-petty/github-workflows/.github/workflows/changes.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
      pull-requests: read
    with:
      filters: |
        k8s:
          - "k8s/**"
        docs:
          - "docs/**"
          - "**/*.md"

  k8s:
    needs: changes
    if: >-
      !cancelled() && fromJSON(needs.changes.outputs.changes).k8s
    # ...
```

The output `changes` is a string, here `{"k8s":true,"docs":false}`. A caller reads one filter with
`fromJSON(needs.<job>.outputs.changes).<filter>`, and a name with a hyphen with
`fromJSON(...)['private-data']`. When the job fails, the output is `{}`, so each filter is `null`
and a job with the condition above is skipped. Add the calling job to the `needs` of the gate job,
so the failure shows there. The gate job of the caller accepts the skip of a job with a condition.

The check of the caller above has the name `Changes / Changes`. The workflow does not report a
check that a ruleset can require: a job that a condition skips reports no such name, so no ruleset
requires a job after the filter. Require the gate job of the caller.

| Input | Content |
| --- | --- |
| `filters` | Required. The filters as YAML text, in the format of dorny/paths-filter. Anchors and aliases work. The text is not the path of a file, and a filter named `changes` fails the job. |
| `predicate-quantifier` | `some` (the default: a file matches a filter when it matches one pattern), `every` or `some-with-excludes`. |
| `all-when-not-pull-request` | `false` by default. `true` gives each filter as `true` for each event that is not a pull request. |
| `fetch-depth` | The commits that the checkout of a push or a merge group fetches. The default is `20`. `0` fetches all commits. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

| Output | Content |
| --- | --- |
| `changes` | One JSON object that maps each filter name to a boolean. |

This repository calls the workflow in the job `changes` of `ci.yml`, with the filters of its check
jobs. The job `changes-output` compares the output of two calls on a fixture filter with the result
that the event must give (`tests/test-changes-output.sh`): the filter `everything` matches each file,
and the filter `nothing` needs a file that matches its two patterns, so it matches none.

### `generated-files.yml`

`.github/workflows/generated-files.yml` (`on: workflow_call`) builds the files of a folder and commits
them to a pull request. Use it when git holds the build of a package, such as the bundle of a page. A
Renovate pull request changes the package and not the bundle, so the check that compares the two
fails. This workflow adds the build to that pull request.

The artifact is the limit between the package code and the token:

| Job | What it does | What it can read |
| --- | --- | --- |
| `Build` | Checks out the head of the pull request, checks `path`, runs `make` with `build-target` and uploads the folder `path` as an artifact | No secret. The checkout keeps no token |
| `Commit` | Checks out the same commit, deletes the entries of `path`, downloads the artifact into `path` and stages it. For a change, it mints a token of the App with the one permission `contents: write`, commits as the bot user of the App and pushes to the branch of the pull request | The key of the App. It runs no make target and no command of a package |

- **A repository in the build.** The job `Commit` fails when the artifact holds a `.git`. git would record
  it as a submodule, and a later git command reads its config, which can name a program to run. The job
  stages the files before the token exists.
- **A new runner for each job.** The package code can change the runner that it runs on. A GitHub-hosted
  runner is new for each job. A self-hosted runner must be a new machine or pod for each job also, as
  the pods of a runner scale set are. Do not call this workflow on a runner that stays.
- **A build that gives the same files.** A push with the token of an App starts the checks of the new
  commit, and it starts this workflow again. The second run builds the same files and makes no commit.
  When it gets other files for the same sources, it fails with `Build is not reproducible`, so one
  call makes no loop. Two calls on one pull request can start each other with no end when both builds
  are not reproducible, also for two folders. Use this workflow only for a build that gives the same
  files each time.
- **The branch of Renovate.** Renovate rebases its branch only when it knows the author of each commit.
  The commit has the email `<ID of the bot user>+<slug>[bot]@users.noreply.github.com`, so use the App
  that Renovate uses. A rebase drops the commit, and the workflow then makes it again.
- **A branch that moves.** The push is no force push. When the branch moves during the run, the job
  `Commit` fails, and the run of the new head adds the files.
- **The folder.** `path` must be a folder that exists in the repository, with letters, digits and the
  characters `.`, `_`, `-` and `/` in its name. It must hold generated files only, because the workflow
  deletes each entry that the build does not write. The commit holds each file of the build, also a file
  that `.gitignore` matches. A new file is not executable. A file that git holds keeps its mode.

The caller grants `contents: read` and passes the key of the App by name. The installation of the App
needs the permission `Contents`, `Read and write`. GitHub gives no secret to the run of a fork, so the
job `Commit` fails there. Limit the call to the author that the workflow is for:

```yaml
on:
  pull_request:
    paths:
      - ui/package.json
      - ui/package-lock.json

permissions: {}

concurrency:
  group: ${{ github.workflow }}-${{ github.event.pull_request.number }}
  cancel-in-progress: true

jobs:
  files:
    name: Generated files
    if: ${{ github.event.pull_request.user.login == 'example-bot[bot]' }}
    uses: dan-petty/github-workflows/.github/workflows/generated-files.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    secrets:
      APP_PRIVATE_KEY: ${{ secrets.EXAMPLE_APP_PRIVATE_KEY }}
    with:
      runs-on: ${{ vars.RUNNER }}
      container: ${{ vars.RUNNER == '' }}
      build-target: ui-files
      path: static
      app-client-id: Iv23liEXAMPLE
      commit-message: "chore(ui): build the static files"
```

| Input | Content |
| --- | --- |
| `build-target` | The make target that writes the folder. Required. |
| `path` | The folder of the generated files, relative to the repository root. Required. |
| `app-client-id` | The client ID of the App, which is public. Required. |
| `commit-message` | The message of the commit. Required. |
| `runs-on` | The runner label of the two jobs. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |
| `container` | Run each job in the devtools image as a container. Pass `false` when the runner is that image. Default: `true`. |

| Secret | Content |
| --- | --- |
| `APP_PRIVATE_KEY` | The private key of the App. Required. |

`tests/test-generated-files.sh` runs the scripts of the steps in a scratch repository, and checks that
the job `Build` reads no secret and that the job `Commit` runs no build tool.

### `ghcr-retention.yml`

`.github/workflows/ghcr-retention.yml` (`on: workflow_call`) deletes old versions of the container
packages of the caller in GitHub Container Registry. Its one job, `GHCR retention`, runs
[dataaxiom/ghcr-cleanup-action](https://github.com/dataaxiom/ghcr-cleanup-action) (BSD-3-Clause), which
Renovate keeps at a commit SHA with the version in a comment. The job does not run in the devtools image,
because the action runs on Node.js. It uses the token of the caller (`github.token`). A called workflow
gets the `github.repository` of its caller, so the action changes only the packages of the caller.

The calling job must grant `packages: write`. A called workflow cannot raise the permissions of its
caller, so a call with no grant fails at startup. The package must give write access to the
repository of the caller (the setting of the package, "Manage Actions access").

```yaml
on:
  schedule:
    - cron: "17 3 * * *"
  workflow_dispatch:

permissions: {}

jobs:
  retention:
    name: GHCR retention
    uses: dan-petty/github-workflows/.github/workflows/ghcr-retention.yml@<sha> # vX.Y.Z
    permissions:
      packages: write
    with:
      packages: example-app,example-app/devcontainer
      delete-untagged: true
      delete-tags: sha256-*
      exclude-tags: v*,latest,buildcache
      older-than: 30 days
      dry-run: true
```

Each input goes to the action input of the same name. The action reads a boolean `false` as a set
value, so `delete-untagged: false` makes the action delete no untagged image.

| Input | Content |
| --- | --- |
| `packages` | Required. The packages to clean, as a comma-separated list of names. |
| `delete-untagged` | `false` by default. `true` deletes each untagged image. |
| `delete-tags` | Empty by default. The tags to delete, as a comma-separated list. A tag can use the wildcard `*`. |
| `older-than` | Empty by default. The age that a version must pass to be a candidate, such as `30 days`. |
| `exclude-tags` | Empty by default. The tags to keep, as a comma-separated list. A tag can use the wildcard `*`. |
| `delete-orphaned-images` | `false` by default. `true` deletes each image whose parent image does not exist, such as an attestation. |
| `delete-ghost-images` | `false` by default. `true` deletes each multi-architecture image whose platform images are all missing. |
| `dry-run` | `false` by default. `true` writes what the action would delete to the log, and deletes nothing. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

Start with `dry-run: true` and read the log: it must list no tag that the caller keeps, such as `v*`,
`latest` and `buildcache`. Then remove the input. `tests/test-ghcr-retention.sh` checks the inputs, the pin
and the map of each input to the action input. This repository calls the workflow in no job of `ci.yml`,
because a call deletes package versions of this repository.

### `k8s-validate.yml`

`.github/workflows/k8s-validate.yml` (`on: workflow_call`) checks Kubernetes manifests, Helm charts
and Prometheus rules. It runs `kustomize build` and `helm template` into `kubeconform -strict` (with
the schemas of [yannh/kubernetes-json-schema](https://github.com/yannh/kubernetes-json-schema) and of
the [datreeio CRDs-catalog](https://github.com/datreeio/CRDs-catalog)), kube-linter and
`trivy config` (each HIGH and CRITICAL finding in the log; the input `trivy-severity` selects the
severities that fail), and `helm lint --strict`, `helm unittest` and
`promtool check rules` (on the listed rule files, on each rendered ConfigMap with the label
`prometheus-rule: "true"` and on each rendered `PrometheusRule`). The render writes each object to its
own file `<n>-kustomize-<root>/` or `<n>-helm-<release>/`, then `<namespace>/` when the object has one, then
`<kind>-<name>.yaml`. Thus each finding names one object, and an entry of an ignore file can name
the file of one object. A chart folder `test-chart` is the test chart of the values template
`../values.yaml` of an upstream chart: it has one dependency, the upstream chart, and gets the
values template under the name of that dependency. Both jobs run in the devtools image, so a caller
gets the tool versions of its tag.

The devtools image holds the schemas of kubeconform in `/usr/local/share/kubeconform`, each source at a
pinned commit, so the step uses no network. A resource with no schema fails the step. The schema of a
new custom resource comes with an update of the image. A caller with `container: false` runs the step
on its own runner: move the runner to an image that holds the folder before the pin of this workflow,
else the step stops with `The schema folder /usr/local/share/kubeconform does not exist`.
`KUBECONFORM_SCHEMAS=<folder>` selects another folder in a local run.

The render adds the repository of each dependency of a chart whose URL is HTTP or HTTPS with
`helm repo add`, under the name of the dependency, because with a `Chart.lock`, `helm dependency
build` stops at a repository that no `helm repo add` added. Then it runs `helm dependency build` of
the chart. It tries the two up to three times, 5 s apart, because github.com can send an expired
link of a release asset, which the download answers with `618 jwt:expired`, and helm does not try a
download again. A failed add fails the attempt, and the error of helm names the URL. Each failed
attempt but the last adds a notice to the run. A chart that fails each attempt fails the job. An
attempt stops at its first failed chart download, so a chart with three or more dependencies whose
links have all expired fails. The `helmCharts` of a Kustomize root have one attempt.

Then the render compares each chart that helm downloaded from an HTTP repository with the SHA-256
digest of its entry in the repository index, with `sha256sum --check --strict`. helm 4.3.2 does not
do this check ([helm/helm#32686](https://github.com/helm/helm/pull/32686)). A chart with other bytes
fails the job. An index entry with no digest adds a notice to the run. A dependency from a `file://`
or an `oci://` repository has no index, so the render does not check its digest.

The job `Validate` reads no config file of the caller except the ones that the inputs below name.
Give the paths and the config files of the checks with the inputs.

```yaml
jobs:
  k8s:
    uses: dan-petty/github-workflows/.github/workflows/k8s-validate.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    with:
      kustomize-roots: |
        k8s/overlays/example
      helm-charts: |
        charts/example
      promtool-rules: |
        k8s/rules/example.rules.yaml
```

| Input | Content |
| --- | --- |
| `kustomize-roots` | The Kustomize folders to build, one on each line. |
| `helm-charts` | The Helm chart folders to lint, render and test, one on each line. Each `ci/*-values.yaml` file of a chart gives one render. |
| `kube-linter-config` | The kube-linter config file of the caller. Empty selects the shared `.kube-linter.yaml` of this repository. |
| `kube-linter-exclude` | The names of the kube-linter checks to turn off, one on each line. The step gives each name to `kube-linter lint --exclude`, so the check is off for each object. For chart-scoped exclusions inside a single job, place a `.kube-linter-exclude` file (one check name per line, `#` comments ignored) inside that chart folder: the step applies those exclusions only to that chart's rendered folder. For one object, set the annotation `ignore-check.kube-linter.io/<check>` on it. Empty turns off no check. |
| `promtool-rules` | The Prometheus rule files to check, one on each line. The step also checks, with no list, the rules of each rendered ConfigMap with the label `prometheus-rule: "true"` (each data value with a `.yml` or `.yaml` key) and of each rendered `PrometheusRule` (its `.spec`). |
| `trivy-ignorefile` | The trivy ignore file of the caller, in the YAML form of trivy (`misconfigurations` with `id`, `paths`, `statement` and `expired_at`), which `trivy config` gets with `--ignorefile`. Empty gives no ignore file: the step reads no `.trivyignore` of the caller root, and it writes a note when the caller root holds one. |
| `trivy-severity` | The severities that fail the step `Run trivy config`: `HIGH,CRITICAL` (default) or `CRITICAL`. Another value fails the step. With `HIGH,CRITICAL`, one `trivy config` scan with `--severity HIGH,CRITICAL` decides the step. With `CRITICAL`, a gate scan with `--severity CRITICAL` decides the step, after a report scan of HIGH and CRITICAL findings that writes them to the log. With either value the log holds each HIGH and CRITICAL finding. |
| `runs-on` | The runner label of the jobs. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |
| `container` | `true` (default) runs the job in the devtools image as a container. `false` runs it on the runner directly, for a runner that is already that image ("Call the reusable workflows"). |
| `check-targets`, `check-image`, `working-directory`, `timeout-minutes` | The inputs of the job `Repository checks` ("Repository checks"). |

Each path is relative to the root of the caller repository. The shared `.kube-linter.yaml` holds
the default checks of kube-linter, five more checks and one custom check. `pvc-prune-protection`:
a PersistentVolumeClaim must have the Argo CD sync options `Prune=false` and `Delete=false`.

A ruleset cannot require the check of a call that a condition can skip: GitHub names it
`<job> / Validate` when it runs and `<job>` when it is skipped. Require a gate job that needs the
call and each job that the condition of the call reads. This repository has no gate workflow: the
caller writes the gate job. It runs with `if: always()`, gets `NEEDS: ${{ toJSON(needs) }}` in its
`env`, and runs the shell condition
`jq -e 'all(.[]; .result == "success" or .result == "skipped")' <<<"$NEEDS"`, which fails the job
when a needed job failed or was cancelled. A gate job that does not need the job that the condition
reads passes when that job fails, because the call is then skipped.

### Repository checks

The job `Repository checks` of `k8s-validate.yml` (check name `<caller job> / Repository checks`)
runs the checks that a repository keeps in its own make targets and scripts, such as the test of
its Kustomize templates or the lint of its rendered Helm charts. It runs only when the caller gives
`check-targets`. The job `Validate` then runs only when the caller also gives one of
`kustomize-roots`, `helm-charts` or `promtool-rules`. A caller that gives no `check-targets` gets
the job `Validate` alone, as before.

The job does the work that each caller of such checks would otherwise repeat with external actions:

1. It checks out the caller repository and the runner script of its own commit
   (`scripts/run-checks.sh`), with the pinned `actions/checkout`. The script leaves the workspace,
   so the checks see only the files of the caller.
2. It runs in the devtools image, so the tools of the image are on `PATH`: a check needs no
   install step for them, and the caller keeps no `mise.toml`, `mise.lock` or tool pin for them.
   With `check-image`, it runs in that image ("An image of the caller").
3. It runs each line of `check-targets` in order.

A line is a make target (`make -- <name>`), or the path of an executable file below
`working-directory` (a name with a `/`), and after a space the minutes that it may run (5 when the
line gives none; a decimal such as `0.5` is allowed, up to 120). The script checks each line before
the first one runs, runs each line in a log group under `timeout`, and stops the process group of a
line that runs too long. The first line that fails or runs too long stops the job with
`::error title=Check failed::<name> failed with exit status <n>` (or `timed out after <n>
minutes`), and a table of the lines in the summary of the run. A make target that fails ends with
the exit status 2 of make, and the log shows the status of its recipe. The checks stay in the
caller: the job holds no check of its own.

```yaml
jobs:
  k8s-checks:
    uses: dan-petty/github-workflows/.github/workflows/k8s-validate.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    with:
      check-targets: |
        test-templates 2
        lint-charts 5
        tests/test-browser-base.sh 3
      timeout-minutes: 30
```

| Input | Content |
| --- | --- |
| `check-targets` | The checks, one on each line, as above. Empty skips the job. |
| `check-image` | The image of the job, `<image>:<tag>@sha256:<digest>`. Empty, the default, selects the devtools image ("An image of the caller"). |
| `working-directory` | The folder of the caller in which the lines run. The default is the root. |
| `timeout-minutes` | The time limit of the job, 30 by default. Give the sum of the minutes of the lines and 5 more, so the limit of a line fires first. |

The code of the caller runs in the job, and the job gets only `contents: read`. A caller passes it
no secret.

#### An image of the caller

A check can need a tool that the devtools image does not hold, such as one exact release of a command.
The caller then gives the image that holds the tool in `check-image`:

```yaml
jobs:
  dashboards:
    uses: dan-petty/github-workflows/.github/workflows/k8s-validate.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    with:
      check-image: ghcr.io/example/tools:1.2.3@sha256:<digest>
      check-targets: |
        lint-dashboards 2
      timeout-minutes: 7
```

- The value is a tag with its digest. An image with no digest never starts, and the first step fails the
  job. The Renovate manager `github-actions` does not read an input, so the caller updates the pin with a `regex` custom
  manager.
- The image can read the job token, which has `contents: read`: the checkout runs in the image. Give only an
  image that you trust with the files of the repository.
- The job pulls the image with no login, so the image must be public.
- The image must hold bash, git, make, awk, grep and coreutils. The job runs in it as root, whatever user the
  image names, because the workspace belongs to the user of the runner.
- An image always starts a container, so the runner needs Docker. The input `container` does not apply to the
  job. A pod of a runner scale set with no container support cannot run it: give no `runs-on` in that call.

### `image.yml`

`.github/workflows/image.yml` (`on: workflow_call`) builds, smoke tests and scans the container images of
a caller. Its one job `Image` handles all targets of a call, so the targets share one build graph and
one runner. It runs these steps. The first step and the steps after the build run the script
`scripts/image-check.sh` of the commit of the workflow, which a local run can also run, and each step
reads each input through `env`:

| Step | Command |
| --- | --- |
| Select the Buildx driver | `docker info`: `docker` with the containerd image store of the runner, `docker-container` with the other image store |
| Set up Buildx | [`docker/setup-buildx-action`](https://github.com/docker/setup-buildx-action) with that driver |
| Build and load the targets | [`docker/bake-action`](https://github.com/docker/bake-action) of the targets of `targets` from the file `bake-file`, with `load: true` and `push: false`. The bake file sets the tag, the `cache-from` and the `no-cache-filter` of each target. The workflow adds no `cache-to`, so a pull request writes no cache |
| Read the tags | `docker buildx bake --print`: the first tag of each target |
| Build the smoke stage | When `smoke-dockerfile` is set: the stage `<target>-smoke` of that file for each target, with the build argument `<TARGET>_IMAGE` set to the tag. `<TARGET>` is the target name in upper case, with `_` in place of `-`. The build context is the repository root |
| Run the smoke command | When `smoke-command` is set: that command in the repository root for each target, with the environment variables `TARGET` and `IMAGE_REF` |
| Scan | [Trivy](https://trivy.dev/) of each image at the same time (`docker run` of the Trivy image, pinned by digest), for the severities `HIGH` and `CRITICAL`, with `--config /dev/null`, `--scanners vuln` and `--ignore-unfixed`. A second scan of a gate target decides the gate on the severities of `gate-severity`. The scan gets one valid Trivy database for all targets in `STATE_DIR/trivy-cache` ("[`trivy-db.yml`](#trivy-dbyml)"), links it into a per-target cache `STATE_DIR/trivy-caches/<target>`, and mounts each target cache at `/cache` with `TRIVY_CACHE_DIR=/cache`, so parallel scans take no shared cache lock. The scan reads the file `.trivyignore.yaml` of the caller when it exists. A target of `report-only-targets` gets the exit code 0. The scan of each target writes one SARIF file with the id `trivy-image-<target>/` |
| Upload | `github/codeql-action/upload-sarif` of the folder of the SARIF files, also when a scan failed. Code scanning shows one analysis for each target, with the category `trivy-image-<target>` |
| Fail on a scan | After the upload, the job fails when a gate target holds a finding of `gate-severity`, or when a scan did not finish |

The scan passes `--config /dev/null` to every Trivy image invocation, so a caller's root
`trivy.yaml` cannot change an image scan. It passes `--scanners vuln` and `--ignore-unfixed`, so
secret scanning is off and an unfixed finding does not fail the gate. Before the scan, the job restores
the copies of the databases that `trivy-db.yml` keeps in the cache of the caller. Trivy uses a copy that is
still valid, and makes no request for it. When the copy is old or missing, Trivy downloads the database,
and the scan step fails when it cannot. So an old database never decides a scan, and a caller with no
`trivy-db.yml` gets one download for each job. The job log names the time at which the database gets old. When a target holds a
`HIGH` or `CRITICAL` finding, also a report-only one, a Trivy scan with `--format table` and no
output file prints the findings in the job log. So with `gate-severity: CRITICAL`, a `HIGH` finding reaches the SARIF file
and the job log, and does not fail the job.

The image store of the runner selects the builder. The
[`docker` driver](https://docs.docker.com/build/builders/drivers/) builds in the Docker Engine, so it
loads each image with no tar copy. The build step takes its builder from the setup step, so it uses no
other builder that the runner selected before the job. The driver reads a `registry` cache only with the
[containerd image store](https://docs.docker.com/engine/storage/containerd/) (see
[cache backends](https://docs.docker.com/build/cache/backends/)). Docker Engine 29 uses that store on
a new installation, and so does `ubuntu-26.04`. A runner with the other store keeps the
`docker-container` builder, which reads the cache and copies each image to the engine as a tar file.

This limits the caches that the bake file of a caller can name. With the containerd image store, the
`docker` driver supports only the `inline`, `local`, `registry` and `gha`
[cache backends](https://docs.docker.com/build/cache/backends/). So an `s3` or `azblob` cache does not
work on such a runner, which includes `ubuntu-26.04`.

The job runs on a runner with Docker. The caller grants `contents: read` and `security-events: write`,
because a called workflow can only lower the permissions of its caller. A job that calls a reusable
workflow cannot set `timeout-minutes`, so the limits are inputs.

```yaml
jobs:
  image:
    name: Image
    uses: dan-petty/github-workflows/.github/workflows/image.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
      security-events: write
    with:
      bake-file: docker-bake.hcl
      targets: |
        app
        worker
      smoke-dockerfile: smoke.Dockerfile
      report-only-targets: |
        worker
```

| Input | Content |
| --- | --- |
| `bake-file` | The bake file of the caller, relative to the repository root. Default `docker-bake.hcl`. |
| `targets` | The bake targets, one on each line. A name holds letters, digits, `-` and `_`. Required. |
| `smoke-dockerfile` | The Dockerfile of the smoke stages. Empty builds no smoke stage. |
| `smoke-command` | A shell command for each target. Empty runs no command. |
| `report-only-targets` | The targets that Trivy scans with the exit code 0, one on each line. Empty makes each target a gate target. |
| `gate-severity` | The severities that fail the job: `HIGH,CRITICAL` (default) or `CRITICAL`. Another value fails the scan step. |
| `java-db` | `true` also restores the copy of the Java database, about 1 GB. Set it when an image holds a Java archive. Default `false`. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |
| `timeout-minutes` | The time limit of the job. Default 30. |
| `build-timeout-minutes` | The time limit of each of the steps that build the targets and the smoke stages, and run the smoke command. Default 20. |
| `scan-timeout-minutes` | The time limit of the scan step. Default 10. |

### `trivy-db.yml`

`.github/workflows/trivy-db.yml` (`on: workflow_call`) keeps one copy of the Trivy databases in the GitHub
Actions cache of the caller. The scans of `image.yml` read the copy, so a pull request downloads no
database from a registry. The job `Refresh <database>` runs these steps, with the script
`scripts/trivy-db.sh` of the commit of the workflow:

| Step | Command |
| --- | --- |
| Find the newest copy | [`actions/cache/restore`](https://github.com/actions/cache/tree/main/restore) with `lookup-only: true`, which downloads nothing. The key of a copy ends with the time at which the copy gets old, `NextUpdate` of Trivy |
| Read the time | `needed=false` when the copy stays valid for `min-hours` hours. The job then ends |
| Download the database | `docker run` of the Trivy image, pinned by digest, with `--download-db-only` or `--download-java-db-only`. It fails when no registry answers, and the older copy stays |
| Save the copy | `actions/cache/save` |
| Delete the older copies | The two newest copies stay, because a job can still read the older one |

Trivy builds the vulnerability database each 6 hours, and a build is valid for 24 hours. The Java database
is valid for 3 days. So call the workflow two times a day. A pull request reads only the caches of its own
ref and of the default branch, so the caller must run on the default branch:

```yaml
on:
  schedule:
    - cron: "23 1,13 * * *"
  workflow_dispatch:

permissions: {}

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: false

jobs:
  trivy-db:
    name: Trivy databases
    uses: dan-petty/github-workflows/.github/workflows/trivy-db.yml@<sha> # vX.Y.Z
    permissions:
      actions: write
      contents: read
    with:
      java-db: true
```

The copies need about 2.1 GB of the 10 GB of cache that a repository gets, or about 0.2 GB with no Java
database. Do not read a copy in the scan that gates a release: that scan downloads its own database.

| Input | Content |
| --- | --- |
| `java-db` | `true` also keeps the Java database, which Trivy reads for an image with a Java archive. Default `false`. |
| `min-hours` | The hours that a copy must stay valid, more than the hours between two runs. Default 13. |
| `runs-on` | The runner label of the jobs. It needs Docker, and `gh` for the last step. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

### `opentofu.yml`

`.github/workflows/opentofu.yml` (`on: workflow_call`) checks the OpenTofu code of a caller. Its job
`OpenTofu` runs these steps, with the script `scripts/opentofu-check.sh` of its own commit, which a
local run can also run ("Checks"):

| Step | Command |
| --- | --- |
| Check the format | `tofu fmt -check -recursive -diff` of the folder `directory` |
| Run tflint | `tflint --init` and `tflint --recursive` in the folder `directory`, with the file `tflint-config` |
| Scan each example with trivy config | `trivy config --severity HIGH,CRITICAL` of each example, with the file `trivy-ignorefile`, and with the values of the file `<example>/<name>.tfvars.example` when it exists, so trivy can evaluate the expressions that use a variable |
| Validate each example | `tofu init -backend=false` and `tofu validate` of each example. The init downloads the registry modules and the providers that the lock file of the example names |
| Run the test script of the caller | The script `test-script`, when the caller sets it |

The job runs in the devtools image, which holds OpenTofu, tflint and trivy. So a caller gets the tool
versions of its tag of this repository, and needs no `mise.toml` or `mise.lock`.

The calling job must grant `contents: read`. The job gives its token to the step tflint only, so
tflint reads the plugin releases with the quota of the token.

```yaml
jobs:
  tofu:
    name: Tofu
    uses: dan-petty/github-workflows/.github/workflows/opentofu.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    with:
      directory: tf
      examples: tf/examples/*
      tflint-config: .tflint.hcl
      trivy-ignorefile: tf/.trivyignore.yaml
```

| Input | Content |
| --- | --- |
| `directory` | The folder of the OpenTofu code, for `tofu fmt` and tflint. Empty selects the repository root. |
| `examples` | The example folders, one path or pattern on each line. A pattern that matches no folder fails the job. Empty selects each folder of `examples/` in `directory`, and a `directory` with no such folder has no example. |
| `tflint-config` | The tflint config file. Empty gives tflint the file `.tflint.hcl` of each folder, as tflint reads it. |
| `trivy-ignorefile` | The trivy ignore file, in the YAML form of trivy (`misconfigurations` with `id`, `paths`, `statement` and `expired_at`). Empty gives no ignore file, so trivy reads its default file `.trivyignore` of the repository root. |
| `test-script` | An executable script of the caller, which the job runs after the checks of the examples, with OpenTofu, tflint and trivy on `PATH`. Empty runs no script. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |
| `container` | `true` (default) runs the job in the devtools image as a container. `false` runs it on the runner directly, for a runner that is already that image ("Call the reusable workflows"). |

Each path is relative to the root of the caller repository. With the caller above, the check has the
name `Tofu / OpenTofu`. A ruleset cannot require the check of a call that a condition can skip: see
"`k8s-validate.yml`" for the gate job that a ruleset requires instead.

### `pages.yml`

Builds a site and publishes it on GitHub Pages. The job Build has the permission `contents: read`
only. The job Deploy publishes the result of Build to the environment `github-pages`, and runs only
with `deploy: true`. Pass `deploy: false` on a pull request to check the build and publish nothing.
The repository must have a Pages site with the source GitHub Actions before the first deploy.

With no `site-path` and no `build-command`, Build makes the documentation site of the repository with
`devops docs site build --renderer vue`, and checks the page, the search index and the interface
files. The question `pages_workflow` of [copier.yml](copier.yml) renders a caller for this site, and
with the question `pages_site_path` the caller publishes a folder of the repository in its place.

A repository that is itself a static site gives its folder in `site-path`:

```yaml
on:
  push:
    branches: [main]
  pull_request:
permissions: {}
concurrency:
  group: pages-${{ github.event.pull_request.number || github.ref }}
  cancel-in-progress: false
jobs:
  pages:
    name: Pages
    uses: dan-petty/github-workflows/.github/workflows/pages.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
      pages: write
      id-token: write
    with:
      deploy: ${{ github.event_name == 'push' }}
      build-command: node tools/site.mjs
      site-path: dist
```

| Input | Default | Effect |
| --- | --- | --- |
| `deploy` | `false` | Uploads the site and publishes it. |
| `site-path` | empty | The folder of the finished static site, relative to the repository root. The job fails when the folder has no `index.html`. The upload leaves out each file and folder whose name starts with a dot. Everything else in the folder becomes public, so give a folder that holds only the site. |
| `build-command` | empty | The command that makes the folder of `site-path`. It runs in bash from the repository root with the tools of the devtools image, and it has 6 minutes. The job fails when a line of the command fails, or when `site-path` is empty. Leave it empty when the folder is in the repository. |
| `strict` | `true` | Documentation site only: a defect of the navigation or of the build commit fails the build. |
| `project-review-url` | empty | Documentation site only: the address of the link "Project review" in the navigation. |
| `site-title` | empty | Documentation site only: the title of the site. Empty takes the title of `zensical.toml` or the name of the repository. |
| `devops-cli-ref` | `main` | Documentation site only: the version of devops-cli that builds the site when the image or the runner holds no `devops`. |
| `runs-on` | empty | The runner label of the job Build ("Call the reusable workflows"). The job Deploy always uses the GitHub-hosted runner. |
| `container` | `true` | Runs the job Build in the devtools image. Pass `false` when the runner is already that image. |

### `pr-title.yml`

`.github/workflows/pr-title.yml` (`on: workflow_call`) checks the title of a pull request with
`cz check` of [commitizen](https://github.com/commitizen-tools/commitizen): a Conventional
Commit, with a first line of at most 72 characters ("Releases"). The job runs
`cz check --allowed-prefixes --message-length-limit 72 --message "$PR_TITLE"` in the devtools
image, after it checks out the repository of the caller. `--allowed-prefixes` with no value refuses
a title such as `Merge ...`, which release-please cannot read, and `--message-length-limit 72` sets
the limit, because `cz check` ignores `message_length_limit` of a configuration file. The job runs
`cz` with no `--config`, so commitizen reads the configuration file of the caller, such as
`[tool.commitizen]` in `pyproject.toml`, and with no file it uses its defaults: each type of
Conventional Commits and any scope. The workflow takes no list of scopes.

The workflow checks the title only, not the subject of a commit. So a repository that calls it sets
`squash_merge_commit_title` to `PR_TITLE`, the default of the OpenTofu module `github-repository` of
dan-petty/infra. The squash commit then gets the title of the pull request, also when the pull
request has one commit.

The scope of a title is free: the titles of the repository template and of Renovate, such as
`chore(deps)`, the release pull request of release-please (`chore(main)`) and the plan pull request
of devops-cli (`docs(spec)`) pass with no entry. The Copier answer `scopes` only gives the labels
`scope/*`. A repository that wants other types or a stricter rule keeps its own commitizen
configuration file.

A caller grants `contents: read`, because the job checks out the repository. The workflow declares
no input `scopes`, so a caller that passes it fails with an error for an unknown input.
`copier update` writes the current caller for a rendered repository.

```yaml
on:
  pull_request:
    types: [opened, edited, synchronize, reopened]
    branches:
      - main

permissions: {}

jobs:
  pr-title:
    name: PR title
    uses: dan-petty/github-workflows/.github/workflows/pr-title.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
```

The type `edited` runs the check again after a change of the title. The check of the caller above
has the name `PR title / Semantic PR title`.

| Input | Content |
| --- | --- |
| `container` | Run the job in the devtools container (`true`, default). Pass `false` when the runner is already the devtools image. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

### `pre-commit.yml`

`.github/workflows/pre-commit.yml` (`on: workflow_call`) runs `pre-commit run --all-files` on the
checkout of the caller, so a person, an agent and CI run the same hooks of its
`.pre-commit-config.yaml` ("Pre-commit hooks"). Its job runs in the devtools image, which holds
pre-commit, and pre-commit fetches the hook repositories of the caller. The hooks of the stages
`commit-msg` and `pre-push` run on a commit and a push, not in this job. A pull request run has a
detached head, so the hook `no-commit-to-branch` passes.

The calling job grants `contents: read`. The caller that the repository template renders runs on
`pull_request` only, and sets a group of its own for each pull request that cancels an older run of
the same pull request:

```yaml
on:
  pull_request:
    branches:
      - main

concurrency:
  group: ${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}

permissions: {}

jobs:
  pre-commit:
    name: Pre-commit
    uses: dan-petty/github-workflows/.github/workflows/pre-commit.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
```

The check of the caller above has the name `Pre-commit / Run`.

| Input | Content |
| --- | --- |
| `container` | Run the job in the devtools container (`true`, default). Pass `false` when the runner is already the devtools image. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

### `private-data.yml`

`.github/workflows/private-data.yml` (`on: workflow_call`) scans the files of the checkout of the
caller for secrets and private data with [gitleaks](https://github.com/gitleaks/gitleaks) and the
shared rules of the guard ("Private-data guard"). Its job runs in the devtools image, so it runs
gitleaks at the version of the image tag of its own commit.

In a run for a pull request, the job also scans each new commit, from the base branch to the head,
with `scripts/private-data-scan.sh git --log-opts=<base>..<head>`. The hook `private-data-guard`
reads the staged changes only, so it finds nothing in a pull request run, and a later commit can
remove a value that an earlier commit adds. The job then checks out the whole history. A run for a
push scans the files only. The caller that the repository template renders runs on `pull_request`
only, with the same group per pull request as the caller of `pre-commit.yml`.

The calling job grants `contents: read`, and passes the secret `PRIVATE_DOMAINS` by name: the
private domains of the caller, one on each line. So no file holds a real domain. When the run gets no
value, such as a run of a pull request of a fork, the job writes a warning in its log and its
summary, and runs the other rules.

```yaml
on:
  pull_request:
  push:
    branches:
      - main

permissions: {}

jobs:
  private-data:
    name: Private-data guard
    uses: dan-petty/github-workflows/.github/workflows/private-data.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    secrets:
      PRIVATE_DOMAINS: ${{ secrets.PRIVATE_DOMAINS }}
```

The check of the caller above has the name `Private-data guard / Scan`. The call has no condition,
so the check has this name on each run, and a ruleset can require it.

A caller adds its own rules and allowlists in a gitleaks config that
[extends](https://github.com/gitleaks/gitleaks#configuration) the shared rules, and names the file
in the input `gitleaks-config`:

```toml
[extend]
path = ".workflow-source/.gitleaks.toml"

[[allowlists]]
description = "The synthetic addresses of the test fixtures"
targetRules = ["private-ipv4"]
paths = ['''^tests/fixtures/''']
```

The job checks out the shared rules into `.workflow-source` at the root of the repository, and the
shared rules skip that folder. gitleaks reads the path from the root of the repository. The shared
rules extend the default rules of gitleaks, so the config sets no `useDefault`: gitleaks refuses
the two together. Before the scan, the job gives the config one private address, and it fails when
the rule `private-ipv4` does not find it. Thus a config with no such rule, such as one that only
sets `useDefault`, or one that disables the rule, fails the job. An allowlist cannot target the rule
`private-domain`, which a run with no domain does not have. Without the input, the job reads no
gitleaks config file of the caller, such as its `.gitleaks.toml`. gitleaks still reads the
`.gitleaksignore` of the repository and the comments `gitleaks:allow`.

| Input | Content |
| --- | --- |
| `container` | Run the job in the devtools container (`true`, default). Pass `false` when the runner is already the devtools image. |
| `gitleaks-config` | The gitleaks config file of the caller, which extends the shared rules. Empty selects the shared rules. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

| Secret | Content |
| --- | --- |
| `PRIVATE_DOMAINS` | Optional. The private domains of the caller, one on each line. A line that is not a domain name fails the job. |

### `python-dist.yml`

`.github/workflows/python-dist.yml` (`on: workflow_call`) builds the wheel and the sdist of a Python
project and puts them on a release. Its one job, `Python distribution`, runs in the devtools image
and does these steps in this order:

1. `actions/checkout` of the input `ref`, with `persist-credentials: false`.
2. `uv build --python "$PYTHON_VERSION"` with `UV_PYTHON_DOWNLOADS=never`. uv uses the Python of the
   image and downloads no interpreter.
3. `sha256sum` of the wheel and the sdist into `dist/SHA256SUMS.txt`.
4. [actions/attest](https://github.com/actions/attest) of the wheel and the sdist. The step has no
   predicate input, so the action writes the SLSA build provenance. A user checks a file with
   `gh attestation verify <file> --repo <owner>/<repo>`.
5. `gh release upload --clobber` of the wheel, the sdist and `SHA256SUMS.txt` to the release of the
   input `tag`. When the input `publish` is `true`, the same step then runs `gh release edit
   --draft=false`, so the release is published only after the upload passes.

The workflow has no `setup-*` action and no install step: uv, Python 3.14 and 3.15, and gh come
from the image. The input `python-version` must name a Python of the image.

The calling job must grant `contents: write`, `id-token: write` and `attestations: write`. A called
workflow cannot raise the permissions of its caller, so a call with no grant fails at startup. The
release of the input `tag` must exist, as a draft or as a published release.

```yaml
on:
  release:
    types: [created]

permissions: {}

jobs:
  dist:
    name: Python distribution
    uses: dan-petty/github-workflows/.github/workflows/python-dist.yml@<sha> # vX.Y.Z
    permissions:
      contents: write
      id-token: write
      attestations: write
    with:
      ref: ${{ github.sha }}
      tag: ${{ github.event.release.tag_name }}
      publish: true
```

| Input | Content |
| --- | --- |
| `ref` | Required. The commit, tag or branch to build. |
| `tag` | Required. The tag of the release that gets the files. |
| `python-version` | `3.14` by default. The Python of the build. The image holds `3.14` and `3.15`. |
| `publish` | `false` by default. `true` publishes the release after the upload. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

`tests/test-python-dist.sh` checks the inputs, the permissions, the image, the order of the steps,
the gate of the publish step and the pins. This repository calls the workflow in no job of `ci.yml`,
because it holds no Python project and a call changes a release.

### `release.yml`

`.github/workflows/release.yml` (`on: workflow_call`) runs release-please with the token of the
release App ("Releases"). Its job runs in the environment `release` of the caller, which holds the
variable `RELEASE_APP_CLIENT_ID` and the secret `RELEASE_APP_PRIVATE_KEY` of the App. A job that
calls a reusable workflow cannot set `environment`, so the called job sets it. The caller must
still pass the secret by name, and the job then gets the value of the environment secret
([GitHub docs](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows#using-inputs-and-secrets-in-a-reusable-workflow)).
When the caller does not pass the secret, the run stops before the job starts. When the
environment does not hold the variable or the secret, the first step stops the job with an error
that names each missing credential and the command that writes it: `devops tf converge` for the
variable, and `devops repos onboard <repository> --confirm --only 6` for the secret. Keep the key only
in the environment `release`: the workflows of each branch can read a repository secret.

The job turns on auto-merge on each release pull request, so GitHub merges it when its required
checks pass. A release pull request with the label `hold-release` gets no auto-merge. The step
`Enable auto-merge on the release pull request` reads the live labels and the auto-merge state of
each release pull request with
`gh pr view <number> --repo <repository> --json labels,autoMergeRequest`.
For a pull request with the label, the step runs no `gh pr merge --auto`, and it runs
`gh pr merge <number> --disable-auto` when auto-merge is on. So a push to `main` leaves auto-merge
off on a held release pull request, and the release waits for a person who removes the label. A
caller that does not use the label sees no change.

```yaml
on:
  push:
    branches:
      - main

permissions: {}

jobs:
  release:
    name: Release
    uses: dan-petty/github-workflows/.github/workflows/release.yml@<sha> # vX.Y.Z
    permissions: {}
    secrets:
      RELEASE_APP_PRIVATE_KEY: ${{ secrets.RELEASE_APP_PRIVATE_KEY }}
```

| Input | Content |
| --- | --- |
| `config-file` | The release-please config file of the caller, which holds the release type of each package. The default is `release-please-config.json`. |
| `manifest-file` | The release-please manifest file of the caller. The default is `.release-please-manifest.json`. |
| `reviewers` | The GitHub logins to request as reviewers of the release pull request, separated by commas. The default is `dan-petty`. |

| Output | Content |
| --- | --- |
| `release_created` | `true` when the run created the release of the root package, else empty. |
| `tag_name` | The tag of that release, such as `v1.2.3`, else empty. |
| `sha` | The commit of that release, which the tag names, else empty. |

A later job of the caller can publish the release with `needs: release` and
`if: ${{ !cancelled() && needs.release.outputs.release_created == 'true' }}`. With no
`!cancelled()`, a release job that fails after it creates the release, such as at the next release
pull request, skips the later job, and no later run reports that release. A run for a later commit
can create the release, so the job checks out `ref: ${{ needs.release.outputs.sha }}`, not the
commit of the run. The caller that the repository template renders can call a publish workflow of the
repository this way ([templates/README.md](templates/README.md#publish-workflow)).

### `advisories.yml`

`.github/workflows/advisories.yml` (`on: workflow_call`) publishes the draft repository security
advisories that a release makes due. `GITHUB_TOKEN` has no permission for repository advisories, so
the job mints a token of the release App with the one permission `repository_advisories: write`
(the input `permission-repository-advisories` of `actions/create-github-app-token`, which the action
forwards). The job runs in the environment `release` of the caller, as `release.yml` does, and its
job token has `contents: read` only, to list the tags. A person sets "Repository security advisories:
Read and write" on the release App and approves it on the installation, because GitHub has no REST
endpoint for this. Until then the step after the mint writes an `::error::` that names this step, and
the job fails.

The job lists the draft advisories and the tags, and `scripts/publish-advisories.sh` selects the due
drafts. A draft is due when each `vulnerabilities[].patched_versions` names one version (an optional
leading `v` is removed) at or below the released version in the order of `sort -V`. An empty value, a
range and a list are not due. A due draft with no severity, no description or no package is skipped.
When a due version has no release tag, such as when release-please raised the version, the request
also sets `patched_versions` to the released version. Then the script sends one `PATCH` with
`state=published` for each due draft. When GitHub refuses a request, such as with HTTP 422 for a draft
whose temporary private fork has an open pull request, the script keeps the message, goes on with the
next draft and fails at the end. The log and the step summary of a public repository are public, so
they name only the advisories that the job published. For the other drafts they give the count and a
reason code: `later-version`, `not-a-version`, `missing-severity`, `missing-description`,
`missing-package`, `publish-refused` or `publish-failed`.

```yaml
jobs:
  advisories:
    name: Advisories
    needs: release
    if: ${{ !cancelled() && needs.release.outputs.release_created == 'true' }}
    uses: dan-petty/github-workflows/.github/workflows/advisories.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    with:
      tag-name: ${{ needs.release.outputs.tag_name }}
    secrets:
      RELEASE_APP_PRIVATE_KEY: ${{ secrets.RELEASE_APP_PRIVATE_KEY }}
```

The caller grants `contents: read`, because a called workflow cannot raise the permissions of its
caller. The release caller of the repository template renders this job. The job runs after the job
`release`, and after the job `publish` when the caller has one and only when it succeeded, so that
no advisory becomes public before its release ([templates/README.md](templates/README.md)).

| Input | Content |
| --- | --- |
| `tag-name` | The tag of the release that the run created, such as `v1.2.3`. Required. |

### `labels.yml`

`.github/workflows/labels.yml` (`on: workflow_call`) syncs the labels of the file `.github/labels.yml`
of the caller with
[crazy-max/ghaction-github-labeler](https://github.com/crazy-max/ghaction-github-labeler). It creates
each label that GitHub lacks, and sets the color and the description of each label that differs. It
sets `skip-delete: true`, so it deletes no label: the workflow labels `type/*` and `status/*`, which
the file does not list, stay. The job runs no checkout step, because the action reads the file
through the GitHub API at the workflow commit.

The job needs `contents: read` and `issues: write`. The workflow sets `permissions: {}` at the top
level and gives the job these two permissions. A called workflow can only reduce the permissions of
its caller, so the caller grants both on the calling job.

The caller that the repository template renders runs on each push to `main` that changes the labels
file or the caller, and on `workflow_dispatch`. It passes the repository variable `RUNNER`.

```yaml
on:
  push:
    branches:
      - main
    paths:
      - .github/labels.yml
      - .github/workflows/labels.yml
  workflow_dispatch:

permissions: {}

jobs:
  labels:
    name: Labels
    uses: dan-petty/github-workflows/.github/workflows/labels.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
      issues: write
```

| Input | Content |
| --- | --- |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

### `issue-from-file.yml`

`.github/workflows/issue-from-file.yml` (`on: workflow_call`) creates one issue from a Markdown file
of the caller with
[peter-evans/create-issue-from-file](https://github.com/peter-evans/create-issue-from-file). Use it
for work that comes back, such as a weekly evaluation. The caller holds the schedule and the text.
Each run creates a new issue. A missing or empty file fails the job, and the job creates no issue.

The job needs `contents: read` and `issues: write`. The workflow sets `permissions: {}` at the top
level and gives the job these two permissions, and the caller grants both on the calling job.

```yaml
on:
  schedule:
    - cron: "20 5 * * 1"
  workflow_dispatch:

permissions: {}

jobs:
  issue:
    uses: dan-petty/github-workflows/.github/workflows/issue-from-file.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
      issues: write
    with:
      title: "docs: read the links of the README again"
      content-filepath: .github/recurring/links.md
      labels: type/docs
```

| Input | Content |
| --- | --- |
| `title` | The title of the issue. Required. |
| `content-filepath` | The path of the Markdown file, from the repository root. Required. |
| `labels` | The labels of the issue, with a comma or a new line between two labels. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

The output `issue-number` holds the number of the issue. `github-actions[bot]` is the author of the
issue, and an event of its token starts no other workflow.

### `rerun-transient.yml`

`.github/workflows/rerun-transient.yml` (`on: workflow_call`) runs the failed jobs of a workflow run
again, one time, when the log of each failed job shows a temporary cause. `scripts/rerun-transient.sh`
holds the rule. It uses no model and stores no state: GitHub counts the attempts of a run.

| The log of a failed job shows | Result |
| --- | --- |
| A download, a registry (also a layer that it does not serve), a Git server or the network that failed, a server that answered 429 or 5xx, a runner that stopped, or a time limit | The failed jobs run again, and one comment on the pull request names each job and its cause. For a push, only the summary of the job names them |
| A failed test or policy, also when the log holds the text of a network error | No new attempt |
| No known cause | No new attempt |
| GitHub started no job, such as for a spending limit | No new attempt |

One failed job with no temporary cause is enough for no new attempt, because the change then needs a new
commit, which runs each check again. The job also leaves these runs:

- A run that is not the first attempt.
- A run of a pull request that comes from a fork, is closed or has a newer commit.
- A run of a push to another branch than the default branch, or a push with a newer commit on the default
  branch.
- A run of each other event, such as a schedule.

It never changes the code, a check or the pull request, and it never merges.

The line `BLOB_UNKNOWN: blob unknown to registry` is a registry cause. After a registry cause the script
waits 5 minutes before it starts the new attempt, because an outage can last some minutes.
`RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS` replaces the wait; a value that is not a whole number of seconds
prints the name of the variable and its value and leaves the run. After the wait the script reads the
run and its pull request or the default branch again. It leaves the run when the run has its new attempt,
when the pull request is closed, or when there is a newer commit. The script
reads a log with colors. A job whose log request fails with another message than `HTTP 404` or
`HTTP 410` leaves the run as it is, with the name of the job and the reason in the output. For
`HTTP 404` or `HTTP 410`, the annotation of the job gives the cause.

Name only checks in `workflows`. A second attempt of a release or a deploy can do a step twice.

```yaml
on:
  workflow_run: # zizmor: ignore[dangerous-triggers] the job runs no code of the pull request
    workflows: [Checks, Pre-commit]
    types: [completed]

permissions: {}
cache-mode: none

jobs:
  rerun:
    if: >-
      github.event.workflow_run.event == 'pull_request' &&
      github.event.workflow_run.run_attempt == 1 &&
      github.event.workflow_run.conclusion != 'success'
    uses: dan-petty/github-workflows/.github/workflows/rerun-transient.yml@<sha> # vX.Y.Z
    permissions:
      actions: write
      checks: read
      contents: read
      pull-requests: write
    with:
      run-id: ${{ github.event.workflow_run.id }}
      gate-jobs: CI gate
```

This condition takes only the runs of pull requests. A caller whose checks also run on the default branch
can take the runs of a push too. Do this only when no workflow in `workflows` publishes or deploys on a
push:

```yaml
    if: >-
      (github.event.workflow_run.event == 'pull_request' ||
      (github.event.workflow_run.event == 'push' &&
      github.event.workflow_run.head_branch == github.event.repository.default_branch)) &&
      github.event.workflow_run.run_attempt == 1 &&
      github.event.workflow_run.conclusion != 'success'
```

| Input | Content |
| --- | --- |
| `run-id` | The id of the workflow run that failed. Required. |
| `gate-jobs` | The names of the jobs that only join other jobs, one on each line. The job does not judge them. |
| `dry-run` | `true` prints the decision, starts no job again and writes no comment. The default is `false`. |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |

GitHub starts a workflow with the event `workflow_run` from the default branch, with a token that can
write. So the job checks out no commit of the pull request and runs no program of it, and the comment holds
fixed words and the names of the jobs, never the text of a log.

To see the decision for a run, with no change:
`REPOSITORY=<owner>/<name> GATE_JOBS="CI gate" scripts/rerun-transient.sh --dry-run <run-id>`.

### `lint.yml`

`.github/workflows/lint.yml` (`on: workflow_call`) checks the workflows, the shell scripts, the
YAML files and the Renovate config of the caller. Its job runs in the devtools image, so it runs these
linters at the versions of the image tag of its own commit, except the Renovate validator:

| Linter | Runs | Files | Config file of the caller |
| --- | --- | --- | --- |
| [actionlint](https://github.com/kjanat/actionlint), the maintained fork of rhysd/actionlint | Always | The workflows of `.github/workflows/`, with shellcheck on the script of each `run` step | `.github/actionlint.yaml` |
| [shellcheck](https://github.com/koalaman/shellcheck) | Always | Each `*.sh` file that git tracks | `.shellcheckrc` |
| [zizmor](https://docs.zizmor.sh/), offline | Always | `.github/` | `.github/zizmor.yml` |
| [yamllint](https://github.com/adrienverge/yamllint) `--strict` | With a yamllint config file | Each `*.yaml` and `*.yml` file that git tracks, less the files that the config ignores | `.yamllint`, `.yamllint.yaml` or `.yamllint.yml` at the root |
| [renovate-config-validator](https://docs.renovatebot.com/config-validation/) `--strict`, run by [suzuki-shunsuke/github-action-renovate-config-validator](https://github.com/suzuki-shunsuke/github-action-renovate-config-validator) | With a Renovate config file | Each Renovate config file at a default location | `renovate.json`, `.renovaterc` or `.renovaterc.json` at the root, or `renovate.json` in `.github/` or `.gitlab/`, each `.json` file also as `.jsonc` or `.json5` |

A caller turns on yamllint or the validator with the config file. With no such file, the job skips
the step. With `--strict`, a warning of yamllint fails the job, and so does a Renovate config that
needs a migration. It reads no preset that the config extends.

The input `renovate-config-files` adds a second validator run for Renovate config files at other
locations, such as shared presets: one path on each line, relative to the root of the repository.
The action validates only the files that it gets, so the second run leaves the files of the default
locations to the first one, which runs as before. With the input empty, the job has no second run.

The action takes the latest release of the Renovate config validator, so a new release of Renovate
can fail a Renovate config that the last release accepted. Set the options of a linter in its config
file.

The calling job must grant `contents: read`. A called workflow cannot raise the permissions of its
caller, so a call with no grant under `permissions: {}` fails at startup, and actionlint does not
report it
([GitHub docs](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations#supported-keywords-for-jobs-that-call-a-reusable-workflow)).

```yaml
on:
  pull_request:
  push:
    branches:
      - main

permissions: {}

jobs:
  workflows:
    name: Workflows
    uses: dan-petty/github-workflows/.github/workflows/lint.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
```

The check of the caller above has the name `Workflows / Lint`. The call has no condition, so the
check has this name on each run, and a ruleset can require it.

A caller that writes the label of its own runner in a workflow names it in
`.github/actionlint.yaml` (`self-hosted-runner.labels`). The job needs Docker for its container. A
self-hosted runner also needs HTTPS access to `ghcr.io` (the pull of the image) and to the npm
registry (the Renovate validator).

zizmor fails a local call, `uses: ./...` of an action or of a reusable workflow, with the rule
`self-repository`, which asks for the form `$/...`. GitHub supports that form. Use it, as this
repository does. actionlint 1.17.1 of the devtools image checks the inputs and the secrets of such
a call.

| Input | Content |
| --- | --- |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |
| `renovate-config-files` | Extra Renovate config files, one path on each line, validated with `--strict`. Empty validates none. |

### `ansible.yml`

`.github/workflows/ansible.yml` (`on: workflow_call`) checks an Ansible project. Its job runs in the
devtools image, which holds ansible-core and ansible-lint, so a caller gets the versions of its tag of
this repository, and needs no `mise.toml`, `uv.lock` or tool pin for them. The job runs these steps,
each one only when its input asks for it:

| Step | Command | Input |
| --- | --- | --- |
| Install the collections | `ansible-galaxy collection install --force-with-deps -r <requirements-file>`, or the cache of an earlier run with the same file | `requirements-file` |
| Check | `make <check-targets>`, else `ansible-lint` in `lint-directory` | `check-targets`, `lint-directory` |
| Build the collection | `ansible-galaxy collection build`, and a check that it wrote an archive | `collection-directory` |
| Test | the script, run from `working-directory` | `test-script` |

Work that only the caller does, such as a lint wrapper or a test play, is a make target or a script
of the caller. The workflow copies no caller logic. The one install of the job is the step
`Install the collections`: the collections of a project, such as `ansible.posix` or a git collection,
are project dependencies that the image does not hold, and the step puts them in the default
collections path, which each later step reads. The official ansible-lint action does not replace the
step, because it needs `wget` and installs its own ansible-lint, so it cannot run in the image. The
job installs no other package.

The job keeps the installed collections with [actions/cache](https://github.com/actions/cache) under
the digest of the requirements file and the places of the home folder and of the workspace. A run with
an unchanged file restores them and skips the step `Install the collections`, so it also passes while
Ansible Galaxy does not answer. Two rules follow:

- The requirements file names exact versions. A file with a floating version keeps the version of the
  first install, until the file changes or GitHub deletes the cache after 7 days with no read.
- A run on the default branch fills the cache for each pull request, because GitHub gives a pull
  request only the caches of its own runs and of its base and default branches. A caller that runs the
  job on that branch at least one time in 7 days keeps its cache.

The job runs shellcheck on no script, because `lint.yml` checks each `*.sh` file that git tracks: a
caller of both calls `lint.yml` for the scripts and this workflow for the Ansible content.

```yaml
permissions: {}

jobs:
  ansible:
    name: Ansible
    uses: dan-petty/github-workflows/.github/workflows/ansible.yml@<sha> # vX.Y.Z
    permissions:
      contents: read
    with:
      lint-directory: ansible
      collection-directory: ansible
      test-script: tests/test-ansible-collection.sh
```

The check of the caller above has the name `Ansible / Ansible`. A caller that keeps its checks in
make targets passes `check-targets: syntax ansible-lint`.

| Input | Content |
| --- | --- |
| `runs-on` | The runner label of the job. Empty selects `ubuntu-26.04` ("Call the reusable workflows"). |
| `container` | `true` (default) runs the job in the devtools image as a container. `false` runs it on the runner directly, for a runner that is already that image ("Call the reusable workflows"). |
| `working-directory` | The folder of the Ansible project, in which each command runs. Default `.`. |
| `requirements-file` | The requirements file of the collections, relative to `working-directory`, such as `collections/requirements.yml`, with exact versions. Empty installs nothing. |
| `check-targets` | The make targets of the checks, separated by spaces. Empty runs ansible-lint. |
| `lint-directory` | The folder, relative to `working-directory`, in which ansible-lint runs when `check-targets` is empty. Default `.`. |
| `collection-directory` | The folder of the collection (`galaxy.yml`) to build. Empty builds nothing. |
| `test-script` | The path of the executable test script of the caller. Empty runs none. |

Each step has a timeout of 5 minutes at most, and the job has one of 15 minutes.

## The repository holds no private data

The repository is public, and the template writes files into other repositories. It holds no
secret and no value of one environment: no real domain, no host or node name, no private address,
no device path and no token. Templates, tests and documents use `example.com` and the RFC 5737
addresses 192.0.2.0/24, 198.51.100.0/24 and 203.0.113.0/24. The private-data guard of CI refuses
each of these values ("Private-data guard").

## Repository template

`copier.yml` and `templates/repository/` are the Copier template of a new repository.
`devops repos onboard` of devops-cli renders it into each new repository, and the copier manager of
Renovate brings each new release with `copier update`. [templates/README.md](templates/README.md)
tells the questions, the files and the owner of each file.

## Tools

The workflows run in the devtools image, `ghcr.io/dan-petty/devtools`, which holds each tool of the
checks: actionlint, gitleaks, helm, helm-unittest, kube-linter, kubeconform, kustomize, OpenTofu,
promtool, shellcheck, tflint, trivy, yq, zizmor, jq, yamllint, uv, Node, ansible-core, ansible-lint,
pre-commit, Copier, gh, git and make. Each job names the image with `container:` as a tag with its
digest, and the job calls the tools from `PATH`. Renovate updates the image of a reusable workflow with
the prefix `fix(deps)`, so a caller gets new tools with the next release of this repository
("Releases"). This repository holds no `mise.toml`, `mise.lock`, `pyproject.toml`, `uv.lock`,
`package.json` or `package-lock.json`, and a caller needs none for these workflows. The one tool that
the image does not hold is the Renovate config validator, which the action of `lint.yml` brings.

To run a check locally, run its command in the image, with the tag and digest of `ci.yml`:

```sh
podman run --rm -v "$PWD":/w -w /w ghcr.io/dan-petty/devtools:<tag>@<digest> actionlint
```

`tests/test-k8s-validate.sh` also needs the `python3` of the image, which serves its chart
repository on the loopback address.

## Checks

`.github/workflows/ci.yml` runs on each pull request, each push to `main` and each manual run
(`workflow_dispatch`). A job runs only when a change touches the files of its tool, but the jobs
Private-data guard, Workflows and Changes output run on each event. A manual run runs every job.

The check `CI gate` always reports. Its job needs the job Changes and each job that runs or calls a
check. [re-actors/alls-green](https://github.com/re-actors/alls-green) fails it when one of these
jobs fails or is cancelled. It accepts a skip only of a job that has a condition, so Changes, Changes output,
Private-data guard and Workflows must succeed. The ruleset `main` requires `CI gate` and the title
check `PR title / Semantic PR title`. The OpenTofu root `tf/github/dan-petty` of dan-petty/homelab
holds that ruleset. Add each new check job to the `needs` of `CI gate`, and to its `allowed-skips` when the job has a condition.

To run a job locally, run its command from the repository root in the devtools image ("Tools"):

| Job | Command |
| --- | --- |
| Changes output | `tests/test-changes-steps.sh`, and `tests/test-changes-output.sh EVENT DEFAULT ALL` with the outputs of the two fixture calls ([`changes.yml`](#changesyml)) |
| Private-data guard / Scan | `scripts/private-data-scan.sh dir .` |
| Private-data rules | `tests/test-private-data-scan.sh` |
| K8s run | `KUSTOMIZE_ROOTS=tests/fixtures/k8s/tests/example HELM_CHARTS=tests/fixtures/charts/example PROMTOOL_RULES=tests/fixtures/k8s/components/example/rules/example.rules.yaml scripts/k8s-validate.sh all` |
| Ansible / Ansible | In `tests/fixtures/ansible/`: `cd collection && ansible-lint`, then `./test.sh` |
| Ansible targets / Ansible | In `tests/fixtures/ansible/`: `ansible-galaxy collection install -r requirements.yml`, then `make syntax lint` |
| OpenTofu run / OpenTofu | `DIRECTORY=tests/fixtures/opentofu EXAMPLES='tests/fixtures/opentofu/examples/*' TFLINT_CONFIG=tests/fixtures/opentofu/.tflint.hcl TRIVY_IGNORE_FILE=tests/fixtures/opentofu/.trivyignore.yaml TEST_SCRIPT=tests/fixtures/opentofu/test.sh scripts/opentofu-check.sh all` |
| OpenTofu script | `tests/test-opentofu-check.sh` |
| kube-linter config | `tests/test-kube-linter-config.sh` |
| K8s script | `tests/test-k8s-validate.sh` and `tests/test-k8s-validate-trivy.sh` |
| Image script | `tests/test-image-check.sh` |
| Container input | `tests/test-container-input.sh` (in the job Changes output) |
| GHCR retention input | `tests/test-ghcr-retention.sh` (in the job Changes output) |
| Python distribution | `tests/test-python-dist.sh` (in the job Changes output) |
| Generated files | `tests/test-generated-files.sh` (in the job Changes output) |
| Pages | `tests/test-pages.sh` (in the job Changes output) |
| Rerun transient | `tests/test-rerun-transient.sh` (in the job Changes output) |
| Workflows / Lint | `actionlint`, `git ls-files -z '*.sh' \| xargs -0 -r shellcheck`, `zizmor --offline .github/` and `git ls-files -z '*.yaml' '*.yml' \| xargs -0 -r yamllint --strict`. The Renovate validator runs only in CI, as the action of `lint.yml`. |
| Repository template | `tests/test-repository-template.sh` ([templates/README.md](templates/README.md#test)), `tests/test-release-hold.sh`, `tests/test-release-credentials.sh` and `tests/test-publish-advisories.sh` |

## Private-data guard

`scripts/private-data-scan.sh` runs [gitleaks](https://github.com/gitleaks/gitleaks) with the
shared rules of `.gitleaks.toml`: the default rules of gitleaks for secrets, and rules for RFC 1918,
CGNAT and link-local addresses, for names that end in `.lan` or `.local`, and for device paths. The
allowlist admits the k3s default cluster CIDR `10.42.0.0/16` and Service CIDR `10.43.0.0/16`, the
Podman default bridge subnet `10.88.0.0/16`, the AKS Overlay default pod CIDR `10.244.0.0/16`, the
cloud Instance Metadata Service address `169.254.169.254` and `169.254.169.254/32`, the block of
each private range (such as `10.0.0.0/8`), the Kubernetes cluster domain, the pseudo-devices such
as `/dev/null` and `/dev/fuse`, and the Bash socket names `/dev/tcp` and `/dev/udp` with an optional
`/host/port`, which open a TCP or UDP socket and name no hardware. `tests/test-private-data-scan.sh`
holds a case for each rule. The shared rules also skip two folders at the root of the scan:
`.workflow-source`, and `.data`, which holds the cache of devops-cli and which `.gitignore` lists,
because gitleaks does not read `.gitignore`.
This repository holds the one copy of the script, the rules and their test. Another repository runs
them with the workflow `private-data.yml` ("private-data.yml") and with the pre-commit hook
`private-data-guard` ("Pre-commit hooks"), and `ci.yml` calls the same workflow.

The rule `local-network-name` refuses a name that ends in `.lan` or `.local` in each file except the
source code files that the rule `local-network-name-code` scans: `.py`, `.pyi`, `.js`, `.jsx`,
`.mjs`, `.cjs`, `.ts`, `.tsx`, `.go`, `.rs`, `.rb`, `.java`, `.kt`, `.cs`, `.php` and `.swift`. That
rule refuses the name only when a quote, `//` or `@` directly precedes it, so an attribute whose last
name is `local`, such as a module attribute or an enum member, passes, and a host name in a string, a
URL or an address still fails. The limit: in a source code file, a host name in a comment or a
docstring that no quote, `//` or `@` directly precedes passes, so a review reads a new host name that
such a comment holds.

The guard also refuses each domain of the environment variable `PRIVATE_DOMAINS` (one domain on
each line) and each subdomain of it. gitleaks takes no rule from an environment variable, so the
script writes this one rule into a temporary copy of the config. In CI, the value comes from the
Actions secret `PRIVATE_DOMAINS`, so no file holds a real domain. When the secret is not set, the
job writes a warning in its log and its summary, and runs the other rules.

## Pre-commit hooks

Run `pre-commit install` once in each clone. The hooks of `.pre-commit-config.yaml` refuse a commit
on `main`, check the syntax of the YAML, JSON and TOML files, and run the private-data guard on the
staged changes.

The `.pre-commit-config.yaml` that the repository template gives a new repository
([templates/README.md](templates/README.md#files)) adds the git hygiene hooks of
`pre-commit/pre-commit-hooks`, the hook `private-data-guard` below as the secret scan, and the hooks
`commitizen` and `commitizen-branch`, which refuse a commit message and a pushed commit that is not
a Conventional Commit of at most 72 characters in the first line. It sets
`minimum_pre_commit_version` to `4.4.0` and `default_install_hook_types` to `pre-commit`,
`commit-msg` and `pre-push`, so one `pre-commit install` writes each hook. The workflow
`pre-commit.yml` runs the same hooks on a pull request.

Another repository runs the guard on its staged changes with the hook of
[`.pre-commit-hooks.yaml`](.pre-commit-hooks.yaml), at the commit of a release tag ("Pin a
release"). The hook needs pre-commit 4.4.0 or later and the `gitleaks` of the repository on `PATH`,
such as the one of the devtools image. It runs the shared rules. A config of the input
`gitleaks-config` applies in the job only, which checks out the shared rules at the path that the
config extends.

```yaml
repos:
  - repo: https://github.com/dan-petty/github-workflows
    rev: <sha> # frozen: vX.Y.Z
    hooks:
      - id: private-data-guard
```

## License

[MIT](LICENSE).
