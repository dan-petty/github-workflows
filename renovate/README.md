# Renovate presets

This folder holds the shared Renovate presets of the repositories of dan-petty. A repository
extends a preset in its `renovate.json`. github-workflows itself extends them with the `local>` form in
`.github/renovate.json`.

| Preset | Content | Extend it with |
| --- | --- | --- |
| `base.json` | The groups, the labels, the reviewers, the commit messages, the vulnerability alerts and GitHub native squash auto-merge (`platformAutomerge: true`, `automergeStrategy: "squash"`) for each update after the required checks of `main` pass. It keeps the Renovate defaults of `schedule`, `prHourlyLimit`, `prConcurrentLimit`, `rebaseWhen` and `updateNotScheduled` ("Schedule and limits"), so Renovate rebases an open pull request that is behind `main`, also outside the schedule, and the checks run again. An open pull request thus merges on any day, and only when it is not behind `main`. A Python update with no pull request yet is the exception: Renovate rebases its branch only when it conflicts (below). The copier update of the repository template of dan-petty/github-workflows has one branch, with the newest release, and owns the pins of the callers that the template renders ("Copier update"). Renovate leaves each caller of a workflow of infra and each copier render of infra alone ("Move to dan-petty/github-workflows"). | `github>dan-petty/github-workflows//renovate/base` |
| `k8s.json` | The managers of the Kubernetes manifests under `k8s/`: the kubernetes manager on each manifest, the argocd manager on each Application under `k8s/argocd/`, the helm-values manager on each values file and a custom manager for the `spec.imageName` image of a CloudNativePG Cluster. That manager reads the digest of an image that carries one, so Renovate sees the pin that the file holds. The kubernetes and helm-values managers write the digest of an image next to its tag (`pinDigests`) when the dependency carries a tag or version (`matchCurrentValue`), leaving untagged base images whose tag and digest live in `images:` of `kustomization.yaml` alone. The argocd manager writes the digest only for an entry of `kustomize.images`, the one argocd dependency that carries a `replaceString`: a git source and an OCI Helm chart have no field for a digest, so their pin fails in auto-replace. An Argo CD git source that tracks `main` gets no update. A major version of the PostgreSQL image waits for an approval on the Dependency Dashboard, because it is a migration: a pull request of its own changes the image and the name of the archive together, and a new base backup follows. A package rule gives the Ansible collection of infra the lookup name `dan-petty/infra`. Two rules give each update of a file under `k8s/bases/` the commit prefix `fix(deps):` of the vulnerability alerts of `base.json`, and group the Docker minor, patch and digest updates of that folder as `k8s base images`: a branch takes the config of its first update, so a group of its own keeps the prefix. Thus a base image bump releases the pin, and a consumer that pins a release tag can take it (README.md, "Releases"). All pins of infra move in one pull request. | `github>dan-petty/github-workflows//renovate/k8s` |

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": [
    "github>dan-petty/github-workflows//renovate/base",
    "github>dan-petty/github-workflows//renovate/k8s"
  ]
}
```

`base.json` holds the pull request of a Python update that `uv` cannot lock. A rule for the `pep621` manager sets
`prCreation` to `status-success`, and the file reports the status `renovate/artifacts` on each branch
(`statusCheckWhen.artifactError: "always"`). Renovate makes the branch, runs `uv lock`, and opens the pull request
only when the status is green. So a repository needs no `allowedVersions` rule to skip a release that a cap of
another package forbids. The group `python dependencies` leaves `pep621` out, because a group is one branch and one
held update would hold the others, so each `pep621` update has its own pull request. A repository group that has a
package with a cap (for example `fastmcp` with `pydantic-ai`) must keep that package out of the group for the same
reason.

The same rule sets `rebaseWhen` to `conflicted`. Renovate opens no pull request in a run that pushes the branch, and
with automerge the default pushes each branch again after each commit on `main`, so a green update would wait for a
run in which `main` did not move. The rule also sets `keepUpdatedLabel` to `scope/deps`, a label of each pull
request, so an open pull request still follows `main` and its checks run again. A repository with Python updates that
sets its own `labels` must keep `scope/deps` in them.

Thus only a branch with no pull request stands still. A branch that `uv` could not lock stays in the list "Pending
Status Checks" of the Dependency Dashboard. It gets its next try with a new version, with a conflict, or when a
person deletes the branch, because Renovate then makes it again. The end of the cap alone gives no new try, and a
tick of its own box in the dashboard gives none. A tick of a box for a whole list, such as "Create all rate-limited
PRs at once", also makes the branch again. `tests/test-renovate-presets.sh` checks the relations.

`base.json` turns off the update of `required_version` in each `.tf` file. The terraform manager reads
the versions of hashicorp/terraform for this field, and the repositories run OpenTofu. An agent moves
the bound in the pull request that moves the OpenTofu of the devtools image, and `tests/test-renovate-presets.sh` fails when a
lower bound in `tf/modules` or `tf/examples` is above the pin of `tf/github/dan-petty`.

`base.json` started from the rules of the devops-cli preset `.github/renovate/base.json` at
devops-cli commit `4ff4b7c5d`.

The title check allows a first line of at most 72 characters (README.md, "Releases"). With the prefix `chore(deps): `, that leaves a summary of about 60 characters, so `base.json`
shortens a long name in the title. An action and a pre-commit hook lose the words `action` and
`pre-commit hook`, and a name of more than 40 characters also loses its owner. A devcontainer
feature loses the leading part of its reference. A module of a registry is named by the middle part
of its source: `terraform-aws-modules/eks/aws` is `eks`. A container image with a registry host is
named by the last two parts of its reference: `ghcr.io/example/app/service` is `app/service`. A
digest update of such an image leaves out the tag and says `digest`, and a tag update keeps the words
`Docker tag`. So a long name or a long tag can still pass the limit: the title for the tag
`19.1-standard-trixie` of `cloudnative-pg/postgresql` has 81 characters. An image of Docker Hub has
no host, so it keeps its full name and loses the words `Docker tag`:
`otel/opentelemetry-collector-contrib` has the title `update
otel/opentelemetry-collector-contrib to v0.166.0`. The topic sets the commit subject and the title
together, and the title check reads both. The body of the pull request holds the full name. Each
form of the name of infra gets the topic `dan-petty/infra`, each form of the name of
dan-petty/github-workflows gets the topic `dan-petty/github-workflows`, and its copier update gets
`dan-petty/github-workflows template`.

## Schedule and limits

`base.json` sets no `schedule`, no `prHourlyLimit` and no `prConcurrentLimit`, so the Renovate
defaults of Renovate 45 apply:

- `schedule` is `at any time`: Renovate opens a pull request as soon as it finds the release, on
  any day, a major update included. Only a major version of the PostgreSQL image waits (`k8s.json`).
- `prHourlyLimit` is 2: Renovate opens at most 2 pull requests in one hour in a repository.
- `prConcurrentLimit` is 10: a repository has at most 10 open Renovate pull requests.
- `lockFileMaintenance` is on and keeps its default `schedule`, `before 4am on monday` (the
  `timezone` of `base.json` is UTC).

The Renovate images, the SearXNG images and the copier template manager run on the weekly schedule
`* * * * 1` (each Monday, UTC). The Renovate and SearXNG images publish several tags a day. A
branch that groups several updates, such as the group container images, takes the schedule of its
first update (Renovate `generateBranchConfig`), so the weekly rule holds for these images only in a
branch that starts with one of them. A repository that updates the `renovate` npm package gives it
the same rule in its own `renovate.json`. The rule of the vulnerability alerts keeps its limit of 4
concurrent pull requests.

The stack images of dan-petty/devtools (`ghcr.io/dan-petty/devtools/base`, `/python`, `/fullstack`,
`/rust` and `/java`) are the images of the dev containers, and devtools makes 2 to 10 releases a day.
Their updates run on the schedule `* 0-3 * * 1` (Monday before 04:00 UTC), in a group of their own.
The Renovate CronJob runs every 2 hours, so a repository gets at most 2 of these pull requests in a
week. With the full Monday, it gets one for each release of that day. The rule does not match
`ghcr.io/dan-petty/devtools`, the image of the CI jobs. To get a fix before Monday, select the update
in the Dependency Dashboard.

`base.json` groups multi-manager tools (`uv`, `ruff`, `rumdl`, `actionlint`) after the ecosystem
groups so that every pin of one release moves in one pull request.

## Copier update

The copier manager reads `.copier-answers.yml` of a repository that the template of
[dan-petty/github-workflows](https://github.com/dan-petty/github-workflows) rendered, and its pull
request runs `copier update`. Three rules of `base.json` keep template updates clean (#225, #343):

- The github-actions manager leaves the pin of dan-petty/github-workflows in
  `.github/workflows/labels.yml`, `.github/workflows/pages.yml`, `.github/workflows/pr-title.yml`,
  `.github/workflows/pre-commit.yml`, `.github/workflows/private-data.yml` and
  `.github/workflows/release.yml`, the callers that the template renders (`enabled: false` with
  `matchFileNames`). The copier update moves them with the other files of the template. A caller in
  another file, such as one of `k8s-validate.yml`, and the pre-commit hook of the same release get
  their updates on one branch (the group `github-workflows`, `separateMinorPatch: false`).
- The copier manager has one branch: `separateMajorMinor: false` puts each new release into one
  bucket, so Renovate proposes only the newest release, and `separateMinorPatch: false` keeps the
  minor number out of the branch name of a patch update. With the split, a repository at `v0.24.1`
  of the template, then in infra, got a patch branch to `v0.24.3` and a minor branch to `v0.25.2`
  that changed the same files (Renovate 45.1.0 `--dry-run=lookup`).
- The copier manager keeps its own branch (never grouped with `github-actions`, because Renovate
  writes `doAutoReplace` edits to disk before `copier update` runs, which stops with `Destination
  repository is dirty`) and runs weekly on Monday (`* * * * 1`, UTC), so workflow-only releases of
  `dan-petty/github-workflows` during the week open only one pull request instead
  of two.

A repository can hold its own file with the name of one of these callers, which the template does not
render: for example, a `pages.yml` with other paths, with no answer `pages_workflow: true`. No copier
update moves the pin of that file. The repository takes the file of the template with its answer, or
turns the manager on again for the file in `packageRules` of its `.github/renovate.json`:

```json
{
  "matchManagers": ["github-actions"],
  "matchFileNames": [".github/workflows/pages.yml"],
  "matchPackageNames": ["dan-petty/github-workflows"],
  "enabled": true
}
```

## Move to dan-petty/github-workflows

The reusable workflows and the repository template moved from infra to dan-petty/github-workflows
(#217). A release of infra after the move holds neither: a caller at that tag calls a workflow that
does not exist, and `copier update` to that tag writes the files of the root of infra into the
repository and deletes the files of the template, with exit code 0 (Copier 9.19.1). So a rule of `base.json` turns off the github-actions manager and the
copier manager for each form of the name of infra, in each file. A repository moves once:

1. Write `_src_path: https://github.com/dan-petty/github-workflows.git` into
   `.copier-answers.yml`, then run `copier recopy --skip-answered --defaults --overwrite --vcs-ref
   vX.Y.Z` with a release tag of dan-petty/github-workflows. Copier renders the callers
   `labels.yml`, `pr-title.yml` and `release.yml` at the commit of that tag, and keeps the answers.
2. Each other caller, such as one of `k8s-validate.yml`, changes `dan-petty/infra` to
   `dan-petty/github-workflows` in its `uses:` line, at the commit of the same tag. Renovate then
   moves the pin.

## Test

`tests/test-renovate-presets.sh` (the job "Repository checks" of CI) reads `base.json` and
`k8s.json` with `jq`, and checks the relations between the rules: the rule that gives the topic of a
title, the order of the group rules, and the rules that leave a file to another owner. It compares no setting to its value, and it
runs no Renovate: the check "Workflows / Lint" validates `.github/renovate.json`, and no workflow
validates the two presets.
