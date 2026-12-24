#!/usr/bin/env bash
# Tests of the Copier template of a new repository: copier.yml and templates/repository/
# (README.md, "Repository template"). The test renders the template with each answer set into a
# temporary folder, with `copier copy --defaults --vcs-ref HEAD` and no --trust, as
# `devops repos onboard` renders a release tag. --vcs-ref HEAD renders the working tree, also the
# changes that are not committed. Then it checks the rendered files:
#   - the set of files: the release files only when the release flow is on, version.txt only for
#     the release type simple, and no file with the suffix .jinja,
#   - the header comment of the labels template: the answer scopes, the labels scope/* and that the
#     title check reads no labels file,
#   - actionlint on the workflows, yamllint --strict on each YAML file, tomllib on
#     .devops/project.toml, pre-commit validate-config, the schema spec-driven of
#     openspec/config.yaml, and the empty .gitkeep files of openspec/specs/ and
#     openspec/changes/archive/ that `openspec init` writes (git keeps no empty folder),
#   - check-jsonschema on the release-please-config.json and the .release-please-manifest.json of
#     each release type, with the schema URL of the $schema key of the config render, and that a
#     release-type of 5 fails that check,
#   - the answers in the files: the scope labels and their descriptions, the extra labels of
#     extra_labels after the labels of the template, the release type, the keys of the settings
#     baseline github/repository.yaml (no key that the OpenTofu provider owns, no schema file),
#     the secret that the release caller passes by name, the code owner, and the required checks:
#     the title check of the template and each check of the answer required_checks,
#   - the title check: the command of the reusable workflow pr-title.yml (`cz check`) accepts a scoped
#     breaking change and refuses a title with no type and a title of 73 characters, and the title
#     caller passes no scopes,
#   - the hooks of the rendered .pre-commit-config.yaml (#70): they run on the render, one
#     `pre-commit install` writes the hook of each type, and a commit message and a push that
#     commitizen refuses fail,
#   - the pin of each caller of a reusable workflow of this repository: the commit that Copier
#     renders, with the tag (template_ref, else _commit) in a comment, and no bare tag, and no
#     caller of a workflow of dan-petty/infra, the earlier home of the workflows,
#   - a render of a lightweight release tag: each caller pins the commit of the tag. Then the
#     repository writes its own content into each file of _skip_if_exists, and the next tag changes
#     each file of the template. `copier update` (as Renovate runs it) and `copier recopy
#     --overwrite` (the re-adoption of a repository with changed template files) give no conflict,
#     keep each file of _skip_if_exists, and give each other file the render of the next tag,
#   - the publish call of the answer release_publish_permissions: with no answer the release caller
#     has no job publish and .copier-answers.yml no key of the answer. With the answer the job calls
#     .github/workflows/publish.yml of the repository with those permissions, only in a run that
#     creates a release, also when the release job then fails. actionlint checks the inputs of the
#     call against such a workflow, zizmor reports nothing, the reusable release workflow declares
#     each output that the caller reads, and a later `copier update` keeps the job,
#   - that a render of a template folder with no git fails with a message, and writes no `@None`,
#   - that this repository holds each workflow that a caller calls as a reusable workflow, with
#     each secret that the release caller passes,
#   - that Copier refuses a scope that is not a lowercase name, a check name that is not plain, a
#     scope description of an unknown scope, or that is not a plain text of 1 to 100 characters,
#     and an extra label that is a label of the template or that GitHub or the YAML file cannot hold,
#   - that the render fails for publish permissions that are not a mapping of a permission to read,
#     write or none, also for a stored answer of `copier recopy`,
#   - the Pages caller of the answer pages_workflow: it starts on the documents and passes no
#     site-path, and with the answer pages_site_path it passes the folder and starts on its files,
#   - that each answer the template refuses stops `copier copy`, `copier update` and `copier recopy`
#     with a message that names the answer, also for a stored answer of .copier-answers.yml, and that
#     an accepted answer still renders.
# Run it from the repository root in the devtools image: `tests/test-repository-template.sh`.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0
cases=0
# The tag in the comment of the callers of the reusable workflows. A render of a release
# tag gets that tag; a render of HEAD gets the output of git describe, so the test gives a tag.
ref=v1.2.3

# check NAME COMMAND...: run COMMAND, and count a non-zero exit as a failure with its output.
check() {
  local name="$1"
  shift
  cases=$((cases + 1))
  if "$@" >"$work/check.log" 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name"
    sed 's/^/     /' "$work/check.log"
    failures=$((failures + 1))
  fi
}

# expect NAME WANT GOT: WANT and GOT are the same text.
expect() {
  cases=$((cases + 1))
  if [ "$2" = "$3" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1"
    echo "     want: $2"
    echo "     got:  $3"
    failures=$((failures + 1))
  fi
}

# render NAME DATA...: render the template into $work/NAME with the answers DATA (key=value).
render() {
  local name="$1" args=()
  shift
  for data in "$@"; do
    args+=(--data "$data")
  done
  check "$name: copier copy" copier copy --quiet --defaults --vcs-ref HEAD \
    --data "template_ref=$ref" "${args[@]}" "$root" "$work/$name"
}

# files DIR: the files of DIR, one on each line, in sort order.
files() {
  (cd "$1" && find . -type f -printf '%P\n' | LC_ALL=C sort)
}

# pins DIR: each `uses:` line of a caller of this repository in the workflows of DIR, with no
# indent, one on each line, in sort order.
pins() {
  grep -h -E '^[[:space:]]*uses:.*dan-petty/github-workflows/' "$1"/.github/workflows/*.yml |
    sed -E 's/^[[:space:]]+//' | LC_ALL=C sort
}

# pinned DIR TAG: each caller of this repository in the workflows of DIR pins a commit SHA of 40
# characters, with the comment `# TAG`, as the github-actions manager of Renovate writes a digest
# pin. It prints each other caller, such as a bare tag, and fails also when DIR holds no caller of
# this repository.
pinned() {
  local lines
  lines="$(pins "$1")"
  if [ -z "$lines" ]; then
    echo "no caller of dan-petty/github-workflows"
    return 1
  fi
  ! printf '%s\n' "$lines" |
    grep -v -E "^uses: dan-petty/github-workflows/\.github/workflows/[a-z0-9-]+\.yml@[0-9a-f]{40} # ${2//./\\.}\$"
}

# validate NAME [TAG]: the validators of each rendered file of $work/NAME. TAG is the tag in
# the callers, by default $ref.
validate() {
  local dir="$work/$1" yaml=()
  mapfile -t yaml < <(find "$dir" -type f \( -name '*.yaml' -o -name '*.yml' \) | LC_ALL=C sort)
  check "$1: each caller pins a commit SHA with the comment # ${2:-$ref}" \
    pinned "$dir" "${2:-$ref}"
  expect "$1: no caller of a workflow of dan-petty/infra" "" \
    "$(grep -rl 'dan-petty/infra/\.github/workflows' "$dir" || true)"
  check "$1: actionlint" actionlint "$dir"/.github/workflows/*.yml
  check "$1: yamllint --strict" yamllint --strict -c "$root/.yamllint.yaml" "${yaml[@]}"
  check "$1: pre-commit validate-config" pre-commit validate-config "$dir/.pre-commit-config.yaml"
  check "$1: .devops/project.toml is TOML" python -c \
    'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' "$dir/.devops/project.toml"
  expect "$1: the OpenSpec schema" "spec-driven" "$(yq -r '.schema' "$dir/openspec/config.yaml")"
  expect "$1: the empty placeholders of the OpenSpec folders" "0 0" \
    "$(stat -c %s "$dir/openspec/specs/.gitkeep" "$dir/openspec/changes/archive/.gitkeep" | xargs)"
}

# labels NAME: the names of the labels of $work/NAME, on one line.
labels() {
  yq -r '[.[].name] | join(" ")' "$work/$1/.github/labels.yml"
}

# header FILE: the header comment of the template file templates/repository/FILE, on one line, with
# the marker "# " removed. The title check reads no labels file and takes no list of scopes: the
# answer scopes gives the scope/* labels.
header() {
  sed -n '/^[^#]/q; s/^# \{0,1\}//; p' "$root/templates/repository/$1" | tr '\n' ' '
}

# required NAME: the required checks of the ruleset main of $work/NAME, separated by commas.
required() {
  yq -r '[.rulesets[0].rules[] | select(.type == "required_status_checks")
    | .parameters.required_status_checks[].context] | join(",")' "$work/$1/github/repository.yaml"
}

# jobs_of NAME WORKFLOW: the id of each job of the workflow WORKFLOW of $work/NAME, on one line.
jobs_of() {
  yq -r '[.jobs | keys | .[]] | join(" ")' "$work/$1/.github/workflows/$2"
}

# uses NAME WORKFLOW: the `uses` of each job of the workflow WORKFLOW of $work/NAME, on one line.
uses() {
  yq -r '[.jobs[].uses] | join(" ")' "$work/$1/.github/workflows/$2"
}

common='.copier-answers.yml
.devops/project.toml
.github/CODEOWNERS
.github/labels.yml
.github/renovate.json
.github/workflows/labels.yml
.github/workflows/pr-title.yml
.github/workflows/pre-commit.yml
.github/workflows/private-data.yml
.gitignore
.pre-commit-config.yaml
github/repository.yaml
openspec/changes/archive/.gitkeep
openspec/config.yaml
openspec/specs/.gitkeep'
release='.github/workflows/release.yml
.release-please-manifest.json
release-please-config.json'

# The default answers: no release flow (decision D2 of devops-cli#6773: a private repository on the
# Free plan) and no scope of its own. The repository gets no release workflow, no release-please
# file and no environment release.
render defaults
validate defaults
expect "defaults: files" "$(printf '%s\n' "$common" | LC_ALL=C sort)" "$(files "$work/defaults")"
expect "defaults: labels" "scope/ci scope/deps scope/docs" "$(labels defaults)"
# The .gitignore lists the folders that the tools of the repository write: .data/ for the agent
# files of devops roadmap intake, and .venv/ (#54). Each entry stands on a line of its own.
expect "defaults: .gitignore" ".data/ .venv/" \
  "$(grep -x -F -e '.data/' -e '.venv/' "$work/defaults/.gitignore" | LC_ALL=C sort | tr '\n' ' ' | sed 's/ $//')"
# A file under .data/ stays out of `git status --short` in a render (the acceptance criterion of #54).
mkdir -p "$work/defaults/.data/agent"
printf 'x\n' >"$work/defaults/.data/agent/note.md"
ignore_dir="$work/ignore"
cp -R "$work/defaults" "$ignore_dir"
git -C "$ignore_dir" init --quiet
expect "defaults: .data/ is ignored" "" \
  "$(git -C "$ignore_dir" status --short --untracked-files=all | grep -F '.data/' || true)"
rm -rf "$work/defaults/.data" "$ignore_dir"

# The header of the labels template names the answer scopes, the labels scope/* and the title check
# that reads no labels file (#143).
for text in "answer \`scopes\`" 'scope/*' 'no labels file'; do
  expect "labels template header: $text" "1" \
    "$(header .github/labels.yml.jinja | grep -c -F -- "$text" || true)"
done
expect "labels template header: no sentence that the check accepts the scope of a label of the file" "" \
  "$(header .github/labels.yml.jinja | grep -o -F 'PR title check accepts the scope of' || true)"
expect "defaults: no environment" "0" \
  "$(yq -r '.environments // [] | length' "$work/defaults/github/repository.yaml")"

# The settings baseline holds only the settings that the OpenTofu provider has no resource for, and
# the rulesets. The provider owns the keys repository, vulnerability_alerts,
# actions_workflow_permissions and environments (#213).
expect "defaults: the keys of the settings baseline" \
  "code_scanning_default_setup,immutable_releases,private_vulnerability_reporting,rulesets" \
  "$(yq -r 'keys | sort | join(",")' "$work/defaults/github/repository.yaml")"
expect "defaults: one ruleset main with one code_quality rule" "main errors" \
  "$(yq -r '.rulesets | select(length == 1) | .[0] | select(.name == "main") | [.rules[]
    | select(.type == "code_quality") | .parameters.severity] | select(length == 1) | join(" ")
    | "main " + .' "$work/defaults/github/repository.yaml")"
expect "the hand-written schema of the settings baseline is removed" "absent" \
  "$([[ -e "$root/templates/github-repository.schema.json" ]] && echo present || echo absent)"
expect "repository.yaml template header: no schema" "0" \
  "$(header github/repository.yaml.jinja | grep -c -F -- 'github-repository.schema.json' || true)"
expect "github/repository.yaml: no schema" "0" \
  "$(grep -c -F -- 'github-repository.schema.json' "$root/github/repository.yaml" || true)"
expect "templates/README.md: no schema" "0" \
  "$(grep -c -F -- 'github-repository.schema.json' "$root/templates/README.md" || true)"
expect "github/repository.yaml: the keys of the settings baseline" \
  "code_scanning_default_setup,immutable_releases,private_vulnerability_reporting,rulesets" \
  "$(yq -r 'keys | sort | join(",")' "$root/github/repository.yaml")"
expect "defaults: the reusable PR title workflow" \
  "dan-petty/github-workflows/.github/workflows/pr-title.yml" "$(uses defaults pr-title.yml | sed 's/@.*//')"
# The caller of the labels workflow (#165): it syncs the labels of the file on a push to main that
# changes the file or the caller, and on a manual run. It grants the two permissions of the job.
labels_caller="$work/defaults/.github/workflows/labels.yml"
expect "defaults: the reusable labels workflow" \
  "dan-petty/github-workflows/.github/workflows/labels.yml" "$(uses defaults labels.yml | sed 's/@.*//')"
expect "defaults: the triggers of the labels caller" "push workflow_dispatch" \
  "$(yq -r '.on | keys | join(" ")' "$labels_caller")"
expect "defaults: the labels caller runs on main" "main" "$(yq -r '.on.push.branches | join(" ")' "$labels_caller")"
expect "defaults: the labels caller runs for the labels file and the caller" \
  ".github/labels.yml .github/workflows/labels.yml" "$(yq -r '.on.push.paths | join(" ")' "$labels_caller")"
expect "defaults: the labels caller sets no permission at the top level" "{}" \
  "$(yq -o=json -I=0 '.permissions' "$labels_caller")"
expect "defaults: the labels caller grants the two permissions of the job" \
  '{"contents":"read","issues":"write"}' "$(yq -o=json -I=0 '.jobs.labels.permissions' "$labels_caller")"
# shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
expect "defaults: the labels caller takes the runner variable" '${{ vars.RUNNER }}' \
  "$(yq -r '.jobs.labels.with."runs-on"' "$labels_caller")"
expect "labels template header: the workflow Labels creates and updates each label" "1" \
  "$(header .github/labels.yml.jinja | grep -c -F 'The workflow Labels creates and updates' || true)"
expect "defaults: code owner" "* @dan-petty" "$(grep -v '^#' "$work/defaults/.github/CODEOWNERS")"
expect "defaults: template_ref is not in .copier-answers.yml" "null" \
  "$(yq -r '.template_ref' "$work/defaults/.copier-answers.yml")"
expect "defaults: code_coverage is false in .copier-answers.yml" "false" \
  "$(yq -r '.code_coverage' "$work/defaults/.copier-answers.yml")"
expect "defaults: no code_coverage rule" "0" \
  "$(yq -r '[.rulesets[0].rules[] | select(.type == "code_coverage")] | length' "$work/defaults/github/repository.yaml")"

# The ruleset main requires the check of the title caller, which GitHub names "<job of the caller> /
# <job of the reusable workflow>", and each check of the answer required_checks, once. Integration
# 15368 is GitHub Actions: only a job of a workflow can report a required check.
title_check="$(yq -r '.jobs[].name' "$work/defaults/.github/workflows/pr-title.yml") / $(
  yq -r '.jobs[].name' "$root/.github/workflows/pr-title.yml")"
expect "defaults: the required checks" "$title_check" "$(required defaults)"
render checks "required_checks=K8s, Lint / yamllint,K8s"
validate checks
expect "checks: the required checks" "K8s,Lint / yamllint,$title_check" "$(required checks)"
expect "checks: each required check comes from GitHub Actions" "15368" \
  "$(yq -r '[.rulesets[0].rules[] | select(.type == "required_status_checks")
    | .parameters.required_status_checks[].integration_id] | unique | join(",")' \
    "$work/checks/github/repository.yaml")"

# gitq ARGS...: git with a test identity, no signing and no hooks, for the repositories of the test.
gitq() {
  git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false \
    -c tag.gpgsign=false -c core.hooksPath=/dev/null -c init.defaultBranch=main "$@"
}

# The git hygiene hooks of the rendered .pre-commit-config.yaml (#70). The test copies the render of
# the defaults into a git repository, in which pre-commit runs the hooks. The commit of HEAD is not
# on GitHub yet, so the hook repository of this repository is the local checkout.
hooks="$work/hooks"
cp -R "$work/defaults" "$hooks"
hooks_config="$hooks/.pre-commit-config.yaml"
head_commit="$(git -C "$root" rev-parse HEAD)"
expect "hooks: the ids of the hooks" \
  "check-added-large-files check-case-conflict check-executables-have-shebangs check-json check-merge-conflict check-shebang-scripts-are-executable check-symlinks check-toml check-yaml commitizen commitizen-branch destroyed-symlinks detect-private-key end-of-file-fixer mixed-line-ending no-commit-to-branch private-data-guard trailing-whitespace" \
  "$(yq -r '[.repos[].hooks[].id] | sort | join(" ")' "$hooks_config")"
expect "hooks: minimum_pre_commit_version" "4.4.0" "$(yq -r '.minimum_pre_commit_version' "$hooks_config")"
expect "hooks: default_install_hook_types" "pre-commit commit-msg pre-push" \
  "$(yq -r '.default_install_hook_types | join(" ")' "$hooks_config")"
expect "hooks: the arguments of commitizen" "--allow-abort --message-length-limit 72 --commit-msg-file" \
  "$(yq -r '.repos[].hooks[] | select(.id == "commitizen") | .args | join(" ")' "$hooks_config")"
# shellcheck disable=SC2016 # The variable of pre-commit, not of the shell.
expect "hooks: the arguments of commitizen-branch" \
  '--rev-range origin/main..$PRE_COMMIT_TO_REF --message-length-limit 72' \
  "$(yq -r '.repos[].hooks[] | select(.id == "commitizen-branch") | .args | join(" ")' "$hooks_config")"
secret_repo='.repos[] | select(.hooks | map(.id) | contains(["private-data-guard"]))'
expect "hooks: the secret scan is the hook of this repository" \
  "https://github.com/dan-petty/github-workflows" "$(yq -r "$secret_repo | .repo" "$hooks_config")"
# Copier renders the working tree as a temporary commit, so the rev is a commit that only the render
# knows. It is 40 hexadecimal characters, with the tag in a comment, as the pins of the callers are.
secret_rev="$(yq -r "$secret_repo | .rev" "$hooks_config")"
expect "hooks: the secret scan is at a commit, with the tag in a comment" "1" \
  "$(grep -c -x -E "    rev: [0-9a-f]{40} # frozen: ${ref//./\\.}" "$hooks_config" || true)"
expect "hooks: no upstream gitleaks hook" "0" "$(grep -c 'id: gitleaks' "$hooks_config" || true)"
expect "hooks: the render holds no commitizen configuration file" "" \
  "$(find "$hooks" -maxdepth 1 \( -name 'cz.*' -o -name '.cz.*' \) -printf '%f\n')"

# fails NAME TEXT COMMAND...: COMMAND exits non-zero, and its output holds TEXT.
fails() {
  local name="$1" text="$2"
  shift 2
  cases=$((cases + 1))
  if "$@" >"$work/fails.log" 2>&1; then
    echo "FAIL $name: the command exits 0"
    failures=$((failures + 1))
  elif ! grep -q -F -- "$text" "$work/fails.log"; then
    echo "FAIL $name: the output holds no \"$text\""
    sed 's/^/     /' "$work/fails.log"
    failures=$((failures + 1))
  else
    echo "ok   $name"
  fi
}

# The first commit and the remote main, made before the hooks exist.
sed -i -e "s|https://github.com/dan-petty/github-workflows|$root|" -e "s|$secret_rev|$head_commit|" \
  "$hooks_config"
gitq -C "$hooks" init --quiet -b work
gitq -C "$hooks" add --all
gitq -C "$hooks" commit --quiet -m "chore: add the render"
gitq -C "$hooks" branch main
gitq init --quiet --bare -b main "$work/hooks-origin.git"
gitq -C "$hooks" remote add origin "$work/hooks-origin.git"
gitq -C "$hooks" push --quiet origin main
gitq -C "$hooks" fetch --quiet origin
in_hooks() {
  (cd "$hooks" && "$@")
}
check "hooks: pre-commit run --all-files" in_hooks pre-commit run --all-files
for id in check-case-conflict check-symlinks destroyed-symlinks check-executables-have-shebangs \
  check-shebang-scripts-are-executable private-data-guard; do
  check "hooks: pre-commit run $id" in_hooks pre-commit run "$id" --all-files
done

# One `pre-commit install` writes the hook of each type of default_install_hook_types.
check "hooks: pre-commit install" in_hooks pre-commit install
for type in pre-commit commit-msg pre-push; do
  check "hooks: .git/hooks/$type is executable" test -x "$hooks/.git/hooks/$type"
done

# The commit-msg hook. gitq sets core.hooksPath, so these commits run git with no -c core.hooksPath.
hooks_git() {
  git -C "$hooks" -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false "$@"
}
printf 'one\n' >"$hooks/one.txt"
hooks_git add one.txt
fails "hooks: a message with no type fails the commit-msg hook" "commitizen check" \
  hooks_git commit -m "a change with no type"
long_message="feat: $(printf 'a%.0s' $(seq 1 67))"
expect "hooks: the long message has 73 characters" "73" "${#long_message}"
fails "hooks: a first line of 73 characters fails the commit-msg hook" "commitizen check" \
  hooks_git commit -m "$long_message"
check "hooks: a scoped breaking change passes the commit-msg hook" \
  hooks_git commit -m "feat(api)!: add the endpoint"

# The pre-push hook checks each commit of origin/main..<the pushed commit>. The bad commit is made
# with hooks off, as a commit of a clone that did not install them.
git -C "$hooks" branch good
git -C "$hooks" -c core.hooksPath=/dev/null -c user.name=test -c user.email=test@example.com \
  -c commit.gpgsign=false commit --quiet --allow-empty -m "a commit with no type"
fails "hooks: a bad commit fails the pre-push hook" "commitizen check branch" \
  git -C "$hooks" push origin work
check "hooks: a branch of good commits passes the pre-push hook" git -C "$hooks" push origin good

# The title check runs `cz check` in the devtools image (#70). The test runs the command of the step
# with sample titles in a folder with no commitizen configuration, so commitizen uses its defaults.
title_command="$(yq -r '.jobs."semantic-title".steps[] | select(.run != null) | .run' \
  "$root/.github/workflows/pr-title.yml")"
# shellcheck disable=SC2016 # The variable of the step, not of the shell.
expect "pr-title.yml: the command of the title check" \
  'cz check --allowed-prefixes --message-length-limit 72 --message "$PR_TITLE"' "$title_command"
expect "pr-title.yml: no input scopes" "runs-on container" \
  "$(yq -r '.on.workflow_call.inputs | keys | join(" ")' "$root/.github/workflows/pr-title.yml")"
expect "pr-title.yml: the job runs in the devtools image" "1" \
  "$(yq -r '.jobs."semantic-title".container' "$root/.github/workflows/pr-title.yml" | grep -c 'ghcr.io/dan-petty/devtools:' || true)"
expect "pr-title.yml: the job asks for contents: read only" '{"contents":"read"}' \
  "$(yq -o=json -I=0 '.jobs."semantic-title".permissions' "$root/.github/workflows/pr-title.yml")"
expect "pr-title.yml: the job runs no action of the title check" "0" \
  "$(grep -c 'action-semantic-pull-request' "$root/.github/workflows/pr-title.yml" || true)"
mkdir "$work/title"
title() {
  (cd "$work/title" && PR_TITLE="$1" bash -c "$title_command")
}
check "title: a scoped breaking change passes" title "feat(api)!: add the endpoint"
check "title: a type with no scope passes" title "fix: handle an empty list"
fails "title: a title with no type fails" "failed" title "bad title"
fails "title: a title with the type Merge fails" "failed" title "Merge branch main into topic"
fails "title: a title of 73 characters fails" "failed" title "feat: $(printf 'a%.0s' $(seq 1 67))"
check "title: a title of 72 characters passes" title "feat: $(printf 'a%.0s' $(seq 1 66))"
expect "defaults: the title caller passes no scopes" "runs-on container" \
  "$(yq -r '.jobs."pr-title".with | keys | join(" ")' "$work/defaults/.github/workflows/pr-title.yml")"
# shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
expect "defaults: the title caller passes container expression" "\${{ vars.RUNNER == '' }}" \
  "$(yq -r '.jobs."pr-title".with.container' "$work/defaults/.github/workflows/pr-title.yml")"
expect "defaults: the title caller asks for contents: read only" '{"contents":"read"}' \
  "$(yq -o=json -I=0 '.jobs."pr-title".permissions' "$work/defaults/.github/workflows/pr-title.yml")"
expect "this repository: the title caller passes no scopes" "null" \
  "$(yq -r '.jobs."pr-title".with' "$root/.github/workflows/pr-title-caller.yml")"
expect "defaults: the title caller sets no concurrency group" "null" \
  "$(yq -r '.concurrency' "$work/defaults/.github/workflows/pr-title.yml")"

# The callers of pre-commit.yml and private-data.yml (#70) run on pull_request only, with a group per
# pull request that cancels an older run of the same pull request. The title caller sets no group,
# so no event cancels a title run (openspec/specs/pr-title-runs).
for caller in pre-commit private-data; do
  caller_file="$work/defaults/.github/workflows/$caller.yml"
  expect "defaults: the reusable $caller workflow" \
    "dan-petty/github-workflows/.github/workflows/$caller.yml" "$(uses defaults "$caller.yml" | sed 's/@.*//')"
  expect "defaults: the trigger of the $caller caller" "pull_request" \
    "$(yq -r '.on | keys | join(" ")' "$caller_file")"
  # shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
  expect "defaults: the concurrency group of the $caller caller" \
    '${{ github.workflow }}-${{ github.event.pull_request.number || github.run_id }}' \
    "$(yq -r '.concurrency.group' "$caller_file")"
  # shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
  expect "defaults: the $caller caller cancels an older run of a pull request only" \
    "\${{ github.event_name == 'pull_request' }}" "$(yq -r '.concurrency."cancel-in-progress"' "$caller_file")"
  expect "defaults: the $caller caller asks for contents: read only" '{"contents":"read"}' \
    "$(yq -o=json -I=0 '.jobs[].permissions' "$caller_file")"
  # shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
  expect "defaults: the $caller caller takes the runner variable" '${{ vars.RUNNER }}' \
    "$(yq -r '.jobs[].with."runs-on"' "$caller_file")"
  # shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
  expect "defaults: the $caller caller passes container expression" "\${{ vars.RUNNER == '' }}" \
    "$(yq -r '.jobs[].with.container' "$caller_file")"
done
# shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
expect "defaults: the private-data caller passes the secret by name" \
  'PRIVATE_DOMAINS=${{ secrets.PRIVATE_DOMAINS }}' \
  "$(yq -r '.jobs[].secrets | to_entries | map(.key + "=" + .value) | join(" ")' \
    "$work/defaults/.github/workflows/private-data.yml")"
# shellcheck disable=SC2016 # The variables of the step, not of the shell.
expect "private-data.yml: the step of a pull request scans the range of the commits" \
  'if: github.event_name == '"'"'pull_request'"'"' run: .workflow-source/scripts/private-data-scan.sh git --log-opts="$BASE_SHA..$HEAD_SHA"' \
  "$(yq -r '.jobs.scan.steps[] | select(.run != null and (.run | test("git --log-opts"))) | "if: " + .if + " run: " + .run' \
    "$root/.github/workflows/private-data.yml")"
expect "pre-commit.yml: the job runs pre-commit run --all-files" "1" \
  "$(yq -r '.jobs[].steps[].run // ""' "$root/.github/workflows/pre-commit.yml" | grep -c -E '^pre-commit run --all-files' || true)"
expect "pre-commit.yml: the job runs in the devtools image" "1" \
  "$(yq -r '.jobs[].container' "$root/.github/workflows/pre-commit.yml" | grep -c 'ghcr.io/dan-petty/devtools:' || true)"
expect "pre-commit.yml: the job asks for contents: read only" '{"contents":"read"}' \
  "$(yq -o=json -I=0 '.jobs[].permissions' "$root/.github/workflows/pre-commit.yml")"

# With code_coverage=true, the rendered ruleset holds the code_coverage rule with minimum_coverage: 80.
render coverage code_coverage=true
validate coverage
expect "coverage: code_coverage is true in .copier-answers.yml" "true" \
  "$(yq -r '.code_coverage' "$work/coverage/.copier-answers.yml")"
expect "coverage: minimum_coverage is 80" "80" \
  "$(yq -r '.rulesets[0].rules[] | select(.type == "code_coverage") | .parameters.minimum_coverage' "$work/coverage/github/repository.yaml")"

# A long release tag keeps each caller lint-clean: yamllint --strict (validate) refuses a `uses:`
# line over 120 characters that has no disable comment (#299).
render longtag template_ref=v100.100.100 release_flow=true pages_workflow=true
validate longtag v100.100.100

# A render of a release tag, as `devops repos onboard` renders it, with no answer template_ref. The
# source is a git repository with copier.yml and templates/ of the working tree, and lightweight
# tags, as the release tags of this repository. Each caller pins the commit of the tag, with the tag in a
# comment: the text that the github-actions manager of Renovate writes for a digest pin of the tag.
src="$work/src"
mkdir "$src"
cp -R "$root/copier.yml" "$root/templates" "$src/"
gitq -C "$src" init --quiet
gitq -C "$src" add --all
gitq -C "$src" commit --quiet -m "the template"
gitq -C "$src" tag v1.0.0
first="$(git -C "$src" rev-parse 'v1.0.0^{commit}')"
check "tag: copier copy" copier copy --quiet --defaults --vcs-ref v1.0.0 --data release_flow=true \
  "$src" "$work/tag"
validate tag v1.0.0
expect "tag: _commit" "v1.0.0" "$(yq -r '._commit' "$work/tag/.copier-answers.yml")"
expect "tag: each caller pins the commit of the tag" \
  "uses: dan-petty/github-workflows/.github/workflows/advisories.yml@$first # v1.0.0
uses: dan-petty/github-workflows/.github/workflows/labels.yml@$first # v1.0.0
uses: dan-petty/github-workflows/.github/workflows/pr-title.yml@$first # v1.0.0
uses: dan-petty/github-workflows/.github/workflows/pre-commit.yml@$first # v1.0.0
uses: dan-petty/github-workflows/.github/workflows/private-data.yml@$first # v1.0.0
uses: dan-petty/github-workflows/.github/workflows/release.yml@$first # v1.0.0" "$(pins "$work/tag")"

# Each file has one owner. The files of $kept belong to the repository after the first copy
# (_skip_if_exists of copier.yml): the repository writes its own rules into them, and release-please
# writes the version files. The template owns each other file, also the callers: Renovate
# leaves their pins to the copier update. Here the repository of v1.0.0 writes its own content into
# each file of $kept, and the release v1.1.0 changes each file of the template.
kept='.devops/project.toml
.github/renovate.json
.gitignore
.pre-commit-config.yaml
.release-please-manifest.json
release-please-config.json
version.txt'
gitq -C "$work/tag" init --quiet
gitq -C "$work/tag" add --all
gitq -C "$work/tag" commit --quiet -m "the render of v1.0.0"
printf '[kubernetes]\ndir = "k8s"\n' >>"$work/tag/.devops/project.toml"
jq '.packageRules = [{"matchPackageNames": ["example"], "enabled": false}]' \
  "$work/tag/.github/renovate.json" >"$work/renovate.json"
mv "$work/renovate.json" "$work/tag/.github/renovate.json"
printf '  - repo: local\n    hooks: []\n' >>"$work/tag/.pre-commit-config.yaml"
printf '.env\n' >>"$work/tag/.gitignore"
printf '{\n  ".": "1.4.0"\n}\n' >"$work/tag/.release-please-manifest.json"
printf '1.4.0\n' >"$work/tag/version.txt"
jq '.draft = true | ."force-tag-creation" = true' "$work/tag/release-please-config.json" \
  >"$work/release-please-config.json"
mv "$work/release-please-config.json" "$work/tag/release-please-config.json"
gitq -C "$work/tag" commit --quiet --all -m "the content of the repository"
while read -r file; do
  case "$file" in
    *answers_file*) ;;
    *.json | *.json.jinja) sed -i '1a\  "x-release": "v1.1.0",' "$src/templates/repository/$file" ;;
    *) sed -i '1i # The release v1.1.0.' "$src/templates/repository/$file" ;;
  esac
done < <(files "$src/templates/repository")
gitq -C "$src" commit --quiet --all -m "the next release"
gitq -C "$src" tag v1.1.0
next="$(git -C "$src" rev-parse 'v1.1.0^{commit}')"
check "next: copier copy" copier copy --quiet --defaults --vcs-ref v1.1.0 --data release_flow=true \
  "$src" "$work/next"

cp -R "$work/tag" "$work/update"
cp -R "$work/tag" "$work/recopy"

# A repository that re-adopts the template once: Renovate moved its callers to another release, and
# a person changed files of the template. `copier recopy --overwrite` renders v1.1.0 over it.
sed -i -E 's/@[0-9a-f]{40} # v1\.0\.0$/@0000000000000000000000000000000000000000 # v1.0.1/' \
  "$work/recopy"/.github/workflows/*.yml
printf '# An old comment.\n' >>"$work/recopy/.github/CODEOWNERS"
printf -- '- name: "type/bug"\n  color: "D73A4A"\n' >>"$work/recopy/.github/labels.yml"
gitq -C "$work/recopy" commit --quiet --all -m "the changes of a person and of Renovate"

# conflicts DIR: each conflict marker and each rejected hunk (.rej) of DIR.
conflicts() {
  grep -rl --exclude-dir=.git -E '^(<<<<<<<|>>>>>>>)( |$)' "$1" || true
  find "$1" -name '*.rej'
}

# owned DIR: each file of the template in DIR, outside $kept, that differs from $work/next.
owned() {
  local skip=()
  while read -r file; do
    skip+=(-x "$(basename "$file")")
  done <<<"$kept"
  diff -rq -x .git "${skip[@]}" "$work/next" "$1" || true
}

# The copier manager of Renovate runs `copier update --skip-answered --defaults`.
check "update: copier update" copier update --quiet --skip-answered --defaults --vcs-ref v1.1.0 \
  "$work/update"
check "recopy: copier recopy" copier recopy --quiet --skip-answered --defaults --overwrite \
  --vcs-ref v1.1.0 "$work/recopy"
for name in update recopy; do
  dir="$work/$name"
  expect "$name: no conflict" "" "$(conflicts "$dir")"
  # shellcheck disable=SC2086 # Each line of $kept is one path.
  expect "$name: each file of the repository keeps its content" "" \
    "$(git -C "$dir" status --porcelain --untracked-files=all -- $kept)"
  expect "$name: each file of the template is the render of v1.1.0" "" "$(owned "$dir")"
  expect "$name: _commit" "v1.1.0" "$(yq -r '._commit' "$dir/.copier-answers.yml")"
  expect "$name: the settings baseline holds no key of the provider" "0" \
    "$(yq -r '[keys[] | select(. == "repository" or . == "vulnerability_alerts"
      or . == "actions_workflow_permissions" or . == "environments")] | length' \
      "$dir/github/repository.yaml")"
  expect "$name: each caller pins the commit of the next tag" \
    "uses: dan-petty/github-workflows/.github/workflows/advisories.yml@$next # v1.1.0
uses: dan-petty/github-workflows/.github/workflows/labels.yml@$next # v1.1.0
uses: dan-petty/github-workflows/.github/workflows/pr-title.yml@$next # v1.1.0
uses: dan-petty/github-workflows/.github/workflows/pre-commit.yml@$next # v1.1.0
uses: dan-petty/github-workflows/.github/workflows/private-data.yml@$next # v1.1.0
uses: dan-petty/github-workflows/.github/workflows/release.yml@$next # v1.1.0" "$(pins "$dir")"
done

# A repository adds a scope with `copier update` at its own tag. The update writes the scope into
# the labels, and the title caller keeps its pin.
cp -R "$work/tag" "$work/scope"
check "scope: copier update" copier update --quiet --skip-answered --defaults --vcs-ref=:current: \
  --data scopes=api "$work/scope"
expect "scope: the label of the new scope" "1" "$(labels scope | grep -c -w 'scope/api' || true)"
expect "scope: each caller keeps the commit of its tag" "$(pins "$work/tag")" "$(pins "$work/scope")"

# A repository adds the publish call with `copier update` at its own tag, and then takes the next
# release as Renovate does. The release caller keeps the job publish and its permissions, and
# release-please-config.json keeps the content of the repository.
cp -R "$work/tag" "$work/adopt"
check "adopt: copier update with the answer" copier update --quiet --skip-answered --defaults \
  --vcs-ref=:current: --data 'release_publish_permissions={contents: write}' "$work/adopt"
expect "adopt: the jobs of the release caller" "release publish advisories" "$(jobs_of adopt release.yml)"
gitq -C "$work/adopt" add --all
gitq -C "$work/adopt" commit --quiet --allow-empty -m "the publish call"
check "adopt: copier update to the next release" copier update --quiet --skip-answered --defaults \
  --vcs-ref v1.1.0 "$work/adopt"
expect "adopt: no conflict" "" "$(conflicts "$work/adopt")"
expect "adopt: the permissions of the publish job after the next release" '{"contents":"write"}' \
  "$(yq -o=json -I=0 '.jobs.publish.permissions' "$work/adopt/.github/workflows/release.yml")"
# shellcheck disable=SC2086 # Each line of $kept is one path.
expect "adopt: each file of the repository keeps its content" "" \
  "$(git -C "$work/adopt" status --porcelain --untracked-files=all -- $kept)"

# A stored answer that the template refuses stops `copier recopy`. Copier discards a stored answer
# that a validator of copier.yml refuses, and the render then has no job publish.
sed -i 's/contents: write$/contents: wrtie/' "$work/adopt/.copier-answers.yml"
gitq -C "$work/adopt" add --all
gitq -C "$work/adopt" commit --quiet -m "a stored answer with a wrong access"
cases=$((cases + 1))
if copier recopy --quiet --skip-answered --defaults --overwrite --vcs-ref v1.1.0 "$work/adopt" \
  >"$work/stored.log" 2>&1; then
  echo "FAIL copier recopy stops at a stored answer that the template refuses"
  echo "     jobs of the release caller: $(jobs_of adopt release.yml)"
  failures=$((failures + 1))
elif ! grep -q 'The answer release_publish_permissions' "$work/stored.log"; then
  echo "FAIL copier recopy stops at a stored answer that the template refuses: the message is missing"
  tail -n 3 "$work/stored.log" | sed 's/^/     /'
  failures=$((failures + 1))
else
  echo "ok   copier recopy stops at a stored answer that the template refuses"
fi

# The accepted answers still render, and a stored answer that the template refuses stops `copier
# recopy` and `copier update`. Copier 9.19.1 discards a stored answer that a validator of copier.yml
# refuses and takes the default, so the command exits 0 and the render loses content. Each check now
# lives in the template file that uses the answer, so a refused stored answer fails the render with a
# message that names the answer.
accepted="$work/accepted"
check "accepted answers still render: copier copy" copier copy --quiet --defaults --vcs-ref v1.1.0 \
  --data required_checks=K8s,Lint --data scopes=api \
  --data 'extra_labels={certified-by-sentinel: {color: 0E8A16, description: "The sentinel workflow found no violation"}}' \
  "$src" "$accepted"
gitq -C "$accepted" init --quiet
gitq -C "$accepted" add --all
gitq -C "$accepted" commit --quiet -m "the render of the accepted answers"

# refused_stored NAME DIR: `copier recopy --skip-answered --defaults --overwrite` on DIR, whose stored
# answers hold a value that the template refuses, exits nonzero with the message of the template that
# names the answer NAME.
refused_stored() {
  local name="$1" dir="$2"
  local log="$work/refused-$name.log"
  cases=$((cases + 1))
  if copier recopy --quiet --skip-answered --defaults --overwrite --vcs-ref v1.1.0 "$dir" \
    >"$log" 2>&1; then
    echo "FAIL refused stored $name: copier recopy exits 0"
    failures=$((failures + 1))
  elif ! grep -q "The answer $name " "$log"; then
    echo "FAIL refused stored $name: the message of the template is missing"
    tail -n 3 "$log" | sed 's/^/     /'
    failures=$((failures + 1))
  else
    echo "ok   refused stored $name"
  fi
}

# Each refused stored answer: the render of the accepted answers, one refused value of the answer,
# and a commit, as a person or an older template writes it. The value of each case is the default of
# the question, or a value that the template cannot render.
for answer in required_checks code_owner scopes scope_descriptions extra_labels; do
  dir="$work/stored-$answer"
  cp -R "$accepted" "$dir"
  case "$answer" in
    required_checks)
      sed -i 's|^required_checks: .*|required_checks: "K8s,Lint,Build: x"|' "$dir/.copier-answers.yml" ;;
    code_owner)
      sed -i 's|^code_owner: .*|code_owner: dan-petty|' "$dir/.copier-answers.yml" ;;
    scopes)
      sed -i 's|^scopes: .*|scopes: "Bad Scope"|' "$dir/.copier-answers.yml" ;;
    scope_descriptions)
      sed -i 's|^scope_descriptions: {}|scope_descriptions: [docs]|' "$dir/.copier-answers.yml" ;;
    extra_labels)
      sed -i 's|^\( *\)certified-by-sentinel:$|\1scope/docs:|' "$dir/.copier-answers.yml" ;;
  esac
  gitq -C "$dir" add --all
  gitq -C "$dir" commit --quiet -m "a stored answer that the template refuses"
  refused_stored "$answer" "$dir"
done
expect "refused stored required_checks: the ruleset keeps the checks" "K8s,Lint,$title_check" \
  "$(required stored-required_checks)"
expect "refused stored code_owner: the code owner file keeps its content" "* @dan-petty" \
  "$(grep -v '^#' "$work/stored-code_owner/.github/CODEOWNERS")"
for answer in scopes scope_descriptions extra_labels; do
  expect "refused stored $answer: the labels keep the accepted answers" \
    "scope/ci scope/deps scope/docs scope/api certified-by-sentinel" "$(labels "stored-$answer")"
done

# The case `accepted answers still render`: `copier recopy` exits 0, and each file keeps the value of
# the accepted answers.
cp -R "$accepted" "$work/accepted-recopied"
check "accepted answers still render: copier recopy" copier recopy --quiet --skip-answered \
  --defaults --overwrite --vcs-ref v1.1.0 "$work/accepted-recopied"
expect "accepted answers still render: the checks of the ruleset" "K8s,Lint,$title_check" \
  "$(required accepted-recopied)"
expect "accepted answers still render: the code owner" "* @dan-petty" \
  "$(grep -v '^#' "$work/accepted-recopied/.github/CODEOWNERS")"
expect "accepted answers still render: the labels" \
  "scope/ci scope/deps scope/docs scope/api certified-by-sentinel" "$(labels accepted-recopied)"
expect "accepted answers still render: required_checks in .copier-answers.yml" "K8s,Lint" \
  "$(yq -r '.required_checks' "$work/accepted-recopied/.copier-answers.yml")"
expect "accepted answers still render: scopes in .copier-answers.yml" "api" \
  "$(yq -r '.scopes' "$work/accepted-recopied/.copier-answers.yml")"
expect "accepted answers still render: extra_labels in .copier-answers.yml" "certified-by-sentinel" \
  "$(yq -r '.extra_labels | keys | join(" ")' "$work/accepted-recopied/.copier-answers.yml")"

# A release that refuses the stored answer stops `copier update`, as the copier manager of Renovate
# runs it.
check "refused stored required_checks at update: copier copy at the first tag" \
  copier copy --quiet --defaults --vcs-ref v1.0.0 --data required_checks=K8s,Lint \
  "$src" "$work/stored-update"
gitq -C "$work/stored-update" init --quiet
gitq -C "$work/stored-update" add --all
gitq -C "$work/stored-update" commit --quiet -m "the render of v1.0.0"
sed -i 's|^required_checks: .*|required_checks: "K8s,Lint,Build: x"|' \
  "$work/stored-update/.copier-answers.yml"
gitq -C "$work/stored-update" add --all
gitq -C "$work/stored-update" commit --quiet -m "a stored answer that the template refuses"
cases=$((cases + 1))
if copier update --quiet --skip-answered --defaults --vcs-ref v1.1.0 "$work/stored-update" \
  >"$work/stored-update.log" 2>&1; then
  echo "FAIL refused stored required_checks at update: copier update exits 0"
  failures=$((failures + 1))
elif ! grep -q 'The answer required_checks ' "$work/stored-update.log"; then
  echo "FAIL refused stored required_checks at update: the message of the template is missing"
  tail -n 3 "$work/stored-update.log" | sed 's/^/     /'
  failures=$((failures + 1))
else
  echo "ok   refused stored required_checks at update"
fi
expect "refused stored required_checks at update: the ruleset keeps the checks" \
  "K8s,Lint,$title_check" "$(required stored-update)"

# A template folder that is not a git repository gives Copier no commit (_copier_conf.vcs_ref_hash
# is None). The render fails with a message, and writes no caller with `@None`.
mkdir "$work/plain"
cp -R "$root/copier.yml" "$root/templates" "$work/plain/"
cases=$((cases + 1))
if copier copy --quiet --defaults "$work/plain" "$work/plain-render" >"$work/plain.log" 2>&1; then
  echo "FAIL copier refuses a template with no commit"
  pins "$work/plain-render" | sed 's/^/     /'
  failures=$((failures + 1))
elif ! grep -q 'Copier gives no commit of the template' "$work/plain.log"; then
  echo "FAIL copier refuses a template with no commit: the message is missing"
  tail -n 3 "$work/plain.log" | sed 's/^/     /'
  failures=$((failures + 1))
else
  echo "ok   copier refuses a template with no commit"
fi

# The answer scope_descriptions gives a scope label its own description, also a scope of the
# template. Each other scope label gets the description of the template.
render described "scopes=api,worker" \
  'scope_descriptions={api: "The HTTP API in api/", ci: "Workflows: build, scan and publish"}'
validate described
expect "described: the descriptions of the scope labels" \
  "Workflows: build, scan and publish|Dependency pins and the updates of Renovate|README and other documents|The HTTP API in api/|The area worker of this repository" \
  "$(yq -r '[.[] | select(.name | test("^scope/")) | .description] | join("|")' \
    "$work/described/.github/labels.yml")"

# The answer extra_labels gives the repository its own labels that are not scopes, such as a label
# that a workflow of the repository applies. The template writes them after its own labels, with
# the color and the description of the answer, and keeps the answer in .copier-answers.yml, so
# `copier update` and `copier recopy --skip-answered` keep the labels.
render extra release_flow=true scopes=api 'extra_labels={
  certified-by-sentinel: {color: 0E8A16, description: "The sentinel workflow found no violation"},
  needs-guardrail: {color: d93f0b, description: "A fix that a written rule would have prevented"}}'
validate extra
expect "extra: labels" \
  "scope/ci scope/deps scope/docs scope/api autorelease: pending autorelease: tagged certified-by-sentinel needs-guardrail" \
  "$(labels extra)"
expect "extra: the color and the description of each extra label" \
  "certified-by-sentinel 0E8A16 The sentinel workflow found no violation|needs-guardrail d93f0b A fix that a written rule would have prevented" \
  "$(yq -r '[.[] | select(.name | test("^(scope/|autorelease: )") | not)
    | .name + " " + .color + " " + .description] | join("|")' "$work/extra/.github/labels.yml")"
expect "extra: extra_labels in .copier-answers.yml" "certified-by-sentinel needs-guardrail" \
  "$(yq -r '.extra_labels | keys | join(" ")' "$work/extra/.copier-answers.yml")"
expect "defaults: extra_labels is {} in .copier-answers.yml" "{}" \
  "$(yq -o=json -I=0 '.extra_labels' "$work/defaults/.copier-answers.yml")"

# The release flow with each release type, and two scopes of the repository. A scope of the
# template, here docs, comes once.
for type in simple python node; do
  render "$type" release_flow=true "release_type=$type" "scopes=api, worker,docs"
  validate "$type"
  want="$(printf '%s\n%s' "$common" "$release")"
  if [ "$type" = simple ]; then
    want="$(printf '%s\nversion.txt' "$want")"
  fi
  expect "$type: files" "$(printf '%s\n' "$want" | LC_ALL=C sort)" "$(files "$work/$type")"
  expect "$type: labels" \
    "scope/ci scope/deps scope/docs scope/api scope/worker autorelease: pending autorelease: tagged" \
    "$(labels "$type")"
  expect "$type: release type" "$type" \
    "$(jq -r '."release-type"' "$work/$type/release-please-config.json")"
done

# The release files of each release type pass the schema of release-please, with check-jsonschema.
# The schema URL of the config is the $schema key of the render, and the URL of the manifest is that
# URL with the last segment config.json replaced by manifest.json, so the test holds no URL and no
# version of release-please. The check fetches the schema over the network.
for type in simple python node; do
  # shellcheck disable=SC2016 # The key $schema of the JSON file, not a shell variable.
  schema="$(yq -r '."$schema"' "$work/$type/release-please-config.json")"
  check "$type: check-jsonschema release-please-config.json" \
    check-jsonschema --schemafile "$schema" "$work/$type/release-please-config.json"
  check "$type: check-jsonschema .release-please-manifest.json" \
    check-jsonschema --schemafile "${schema%/config.json}/manifest.json" \
    "$work/$type/.release-please-manifest.json"
done
# A release type that is a number fails the schema check, so the check can fail.
jq '."release-type" = 5' "$work/simple/release-please-config.json" >"$work/bad-release-type.json"
# shellcheck disable=SC2016 # The key $schema of the JSON file, not a shell variable.
schema="$(yq -r '."$schema"' "$work/simple/release-please-config.json")"
# The case passes only when the check names the release type in its error. A schema that the check
# cannot fetch also gives a non-zero exit, but with another message.
refused_for_release_type() {
  local log
  ! log="$("$@" 2>&1)" && grep -q "\['release-type'\]: 5 is not of type" <<<"$log"
}
check "simple: check-jsonschema refuses a release-type of 5" \
  refused_for_release_type check-jsonschema --schemafile "$schema" "$work/bad-release-type.json"

# The release caller calls the reusable release workflow of this repository, gives the job token no
# permission, and passes the secret of the release App by name, never with `secrets: inherit`. The
# job of the reusable workflow gets the value of the secret of the environment release.
expect "simple: no environment in the settings baseline" "0" \
  "$(yq -r '.environments // [] | length' "$work/simple/github/repository.yaml")"
expect "simple: the release workflow names no commitizen" "0" \
  "$(grep -c -E 'commitizen|cz ' "$work/simple/.github/workflows/release.yml" || true)"
expect "simple: the reusable release workflow" \
  "dan-petty/github-workflows/.github/workflows/release.yml" "$(uses simple release.yml | sed 's/@.*//')"
expect "simple: the permissions of the release caller" "{}" \
  "$(yq -o=json -I=0 '.jobs.release.permissions' "$work/simple/.github/workflows/release.yml")"
# shellcheck disable=SC2016 # The expression of GitHub Actions, not of the shell.
expect "simple: the secrets of the release caller" \
  'RELEASE_APP_PRIVATE_KEY=${{ secrets.RELEASE_APP_PRIVATE_KEY }}' \
  "$(yq -r '.jobs.release.secrets | select(tag == "!!map") | to_entries |
    map(.key + "=" + .value) | join(" ")' "$work/simple/.github/workflows/release.yml")"

# The job advisories publishes the draft advisories that a release makes due. It needs the job release,
# runs only in a run that created a release, gives the called workflow the tag of the release, passes
# the secret of the release App by name, and grants contents: read, which the job of the called
# workflow needs for its job token.
# shellcheck disable=SC2016 # The expressions of GitHub Actions, not of the shell.
expect "simple: the advisories job" \
  '{"name":"Advisories","needs":"release","if":"${{ !cancelled() && needs.release.outputs.release_created == '\''true'\'' }}","permissions":{"contents":"read"},"with":{"tag-name":"${{ needs.release.outputs.tag_name }}"},"secrets":{"RELEASE_APP_PRIVATE_KEY":"${{ secrets.RELEASE_APP_PRIVATE_KEY }}"}}' \
  "$(yq -o=json -I=0 '.jobs.advisories | del(.uses)' "$work/simple/.github/workflows/release.yml")"
expect "simple: the reusable advisories workflow" \
  "dan-petty/github-workflows/.github/workflows/advisories.yml" \
  "$(yq -r '.jobs.advisories.uses' "$work/simple/.github/workflows/release.yml" | sed 's/@.*//')"
expect "simple: the advisories call passes each input of the reusable workflow" \
  "$(yq -r '[.on.workflow_call.inputs | to_entries[] | select(.value.required == true) | .key] | sort | join(" ")' \
    "$root/.github/workflows/advisories.yml")" \
  "$(yq -r '.jobs.advisories.with | keys | sort | join(" ")' "$work/simple/.github/workflows/release.yml")"
expect "simple: the advisories call passes each secret of the reusable workflow" \
  "$(yq -r '.on.workflow_call.secrets | keys | join(" ")' "$root/.github/workflows/advisories.yml")" \
  "$(yq -r '.jobs.advisories.secrets | keys | join(" ")' "$work/simple/.github/workflows/release.yml")"

# A repository that the template renders at a release tag calls the workflows of this repository
# at that tag, so the same commit holds each workflow that a caller calls, as a reusable workflow
# (on: workflow_call). The release caller passes each secret that the reusable release workflow
# declares.
while read -r called; do
  path="${called#dan-petty/github-workflows/}"
  path="${path%@*}"
  check "this repository holds the reusable workflow $path" yq -e '.on | has("workflow_call")' "$root/$path"
done < <(yq --no-doc -r '.jobs[].uses' "$work/simple"/.github/workflows/*.yml | LC_ALL=C sort -u)
expect "the release caller passes each secret of the reusable release workflow" \
  "$(yq -r '(.on.workflow_call.secrets // {}) | keys | join(" ")' \
    "$root/.github/workflows/release.yml")" \
  "$(yq -r '.jobs.release.secrets | select(tag == "!!map") | keys | join(" ")' \
    "$work/simple/.github/workflows/release.yml")"
# With no answer release_publish_permissions, the release caller has only the job release, and
# .copier-answers.yml holds no key of the answer, so such a repository renders as before.
expect "simple: the jobs of the release caller" "release advisories" "$(jobs_of simple release.yml)"
expect "simple: no release_publish_permissions in .copier-answers.yml" "false" \
  "$(yq -r 'has("release_publish_permissions")' "$work/simple/.copier-answers.yml")"

# With the answer, the release caller also calls the publish workflow of the repository, a file that
# the template does not render. The test writes it into a git repository, as a repository holds it,
# so actionlint checks the inputs of the call against the workflow.
render publish release_flow=true \
  'release_publish_permissions={packages: write, contents: write, id-token: write}'
expect "publish: files" "$(printf '%s\n%s\nversion.txt\n' "$common" "$release" | LC_ALL=C sort)" \
  "$(files "$work/publish")"
gitq -C "$work/publish" init --quiet
cat >"$work/publish/.github/workflows/publish.yml" <<'EOF'
name: Publish

on:
  workflow_call:
    inputs:
      tag-name:
        required: true
        type: string
      sha:
        required: true
        type: string

permissions: {}

jobs:
  assets:
    name: Assets
    runs-on: ubuntu-24.04
    permissions:
      contents: write # Attach the files to the release.
    steps:
      - name: Report the release
        env:
          TAG: ${{ inputs.tag-name }}
          SHA: ${{ inputs.sha }}
        run: echo "$TAG $SHA"
EOF
validate publish
check "publish: zizmor" zizmor --offline "$work/publish/.github/"
expect "publish: the jobs of the release caller" "release publish advisories" "$(jobs_of publish release.yml)"
# The whole job: the call has no secret, and runs only in a run that creates a release, also when
# the release job fails after it creates the release.
# shellcheck disable=SC2016 # The expressions of GitHub Actions, not of the shell.
expect "publish: the publish job" \
  '{"name":"Publish","needs":"release","if":"${{ !cancelled() && needs.release.outputs.release_created == '\''true'\'' }}","uses":"$/.github/workflows/publish.yml","permissions":{"contents":"write","id-token":"write","packages":"write"},"with":{"tag-name":"${{ needs.release.outputs.tag_name }}","sha":"${{ needs.release.outputs.sha }}"}}' \
  "$(yq -o=json -I=0 '.jobs.publish' "$work/publish/.github/workflows/release.yml")"
# zizmor asks for the self-repository form $/ of the call, and actionlint of the devtools image checks
# it, so the render holds no ignore of the rule.
expect "publish: no zizmor ignore of self-repository in the release caller" "0" \
  "$(grep -c 'zizmor: ignore\[self-repository\]' "$work/publish/.github/workflows/release.yml" || true)"
# With a job publish, the job advisories also needs it and runs only when it succeeded: a release can
# stay a draft until the publish workflow publishes it, and an advisory must not become public before
# its release.
# shellcheck disable=SC2016 # The expressions of GitHub Actions, not of the shell.
expect "publish: the advisories job" \
  '{"name":"Advisories","needs":["release","publish"],"if":"${{ !cancelled() && needs.release.outputs.release_created == '\''true'\'' && needs.publish.result == '\''success'\'' }}","permissions":{"contents":"read"},"with":{"tag-name":"${{ needs.release.outputs.tag_name }}"},"secrets":{"RELEASE_APP_PRIVATE_KEY":"${{ secrets.RELEASE_APP_PRIVATE_KEY }}"}}' \
  "$(yq -o=json -I=0 '.jobs.advisories | del(.uses)' "$work/publish/.github/workflows/release.yml")"
expect "publish: the release job gets no permission" "{}" \
  "$(yq -o=json -I=0 '.jobs.release.permissions' "$work/publish/.github/workflows/release.yml")"
expect "publish: the permissions in .copier-answers.yml" \
  '{"contents":"write","id-token":"write","packages":"write"}' \
  "$(yq -o=json -I=0 '.release_publish_permissions | sort_keys(.)' "$work/publish/.copier-answers.yml")"
# actionlint cannot check an output of a workflow of another repository, and an output that the
# reusable workflow does not declare is empty: a checkout of an empty ref takes the commit of the run.
read_outputs="$(yq -o=json '.jobs' "$work/publish/.github/workflows/release.yml" |
  jq -r '.. | strings | scan("needs\\.release\\.outputs\\.([A-Za-z0-9_-]+)") | .[0]' | LC_ALL=C sort -u)"
expect "publish: the outputs that the release caller reads" "release_created sha tag_name" \
  "$(echo "$read_outputs" | xargs)"
for output in $read_outputs; do
  check "publish: the reusable release workflow declares the output $output" \
    yq -e ".on.workflow_call.outputs | has(\"$output\")" "$root/.github/workflows/release.yml"
done

check "release workflow enables auto-merge on the release pull request" \
  yq -e '.jobs.release-please.steps[] | select(.name == "Enable auto-merge on the release pull request")' \
  "$root/.github/workflows/release.yml"
check "release workflow requests review on the release pull request" \
  yq -e '.jobs.release-please.steps[] | select(.name == "Request review on the release pull request")' \
  "$root/.github/workflows/release.yml"

# The case `refused value at copy`: one refused value of each of the five answers stops `copier copy`
# with the message of the template, which names the answer. The template refuses a scope that is not a
# lowercase name, the scope main of the release pull request, the code owner of a GitHub user or team,
# a check name that is not a plain YAML text, a description of a scope that the repository does not
# have, and a description that is not a text of 1 to 100 characters with no quote or backslash.
for data in "scopes=Bad Scope" "scopes=api,main" "code_owner=dan-petty" "required_checks=K8s: lint" \
  "scope_descriptions={api: The API}" 'scope_descriptions={docs: "The \"docs\""}' \
  "scope_descriptions={docs: ''}" "scope_descriptions=[docs]"; do
  cases=$((cases + 1))
  if copier copy --quiet --defaults --vcs-ref HEAD --data "template_ref=$ref" --data "$data" \
    "$root" "$work/refused" >"$work/refused.log" 2>&1; then
    echo "FAIL copier refuses $data"
    failures=$((failures + 1))
  elif ! grep -q "The answer ${data%%=*} " "$work/refused.log"; then
    echo "FAIL copier refuses $data: the message of the template is missing"
    tail -n 3 "$work/refused.log" | sed 's/^/     /'
    failures=$((failures + 1))
  else
    echo "ok   copier refuses $data"
  fi
  rm -rf "$work/refused"
done

# The case `refused value at copy` of an extra label: Copier refuses it with the message of the
# template, which names the answer extra_labels. The template refuses a name of a label of the
# template in any case (scope/* comes from the answer scopes, autorelease: * from release-please), one
# name twice with another letter case, a name that is not a text of 1 to 50 characters, a color that
# is not a text of six hexadecimal digits (123456 with no quotes is a number), no description or a
# description that GitHub or the YAML file cannot hold, a key other than color and description, and a
# list in place of a mapping.
long="$(printf 'x%.0s' {1..51})"
for data in 'extra_labels={scope/docs: {color: DCDCD6, description: "The docs"}}' \
  'extra_labels={Scope/API: {color: DCDCD6, description: "The API"}}' \
  'extra_labels={"autorelease: pending": {color: DCDCD6, description: "Pending"}}' \
  'extra_labels={bug: {color: D73A4A, description: "A"}, BUG: {color: D73A4A, description: "B"}}' \
  'extra_labels={"a \"bug\"": {color: D73A4A, description: "A bug"}}' \
  "extra_labels={$long: {color: D73A4A, description: \"A bug\"}}" \
  'extra_labels={bug: {color: "#D73A4A", description: "A bug"}}' \
  'extra_labels={bug: {color: D73A4, description: "A bug"}}' \
  'extra_labels={bug: {color: 123456, description: "A bug"}}' \
  'extra_labels={bug: {color: D73A4A}}' \
  'extra_labels={bug: {color: D73A4A, description: "A \"bug\""}}' \
  'extra_labels={bug: {color: D73A4A, description: "A bug", colour: D73A4A}}' \
  'extra_labels={bug: D73A4A}' 'extra_labels=[bug]'; do
  cases=$((cases + 1))
  if copier copy --quiet --defaults --vcs-ref HEAD --data "template_ref=$ref" --data "$data" \
    "$root" "$work/refused" >"$work/refused.log" 2>&1; then
    echo "FAIL copier refuses $data"
    failures=$((failures + 1))
  elif ! grep -q 'The answer extra_labels ' "$work/refused.log"; then
    echo "FAIL copier refuses $data: the message of the template is missing"
    tail -n 3 "$work/refused.log" | sed 's/^/     /'
    failures=$((failures + 1))
  else
    echo "ok   copier refuses $data"
  fi
  rm -rf "$work/refused"
done

# The template refuses publish permissions that are not a mapping, a name that is not a permission
# name, and an access other than read, write or none, with its message.
for data in 'release_publish_permissions=[contents]' 'release_publish_permissions=write-all' \
  'release_publish_permissions=[]' 'release_publish_permissions=null' \
  'release_publish_permissions={Contents: write}' \
  'release_publish_permissions={"contents: write\n      x": write}' \
  'release_publish_permissions={contents: admin}' 'release_publish_permissions={contents: true}' \
  'release_publish_permissions={contents: {write: true}}'; do
  cases=$((cases + 1))
  if copier copy --quiet --defaults --vcs-ref HEAD --data "template_ref=$ref" --data release_flow=true \
    --data "$data" "$root" "$work/refused" >"$work/refused.log" 2>&1; then
    echo "FAIL copier refuses $data"
    failures=$((failures + 1))
  elif ! grep -q 'The answer release_publish_permissions' "$work/refused.log"; then
    echo "FAIL copier refuses $data: the message of the template is missing"
    tail -n 3 "$work/refused.log" | sed 's/^/     /'
    failures=$((failures + 1))
  else
    echo "ok   copier refuses $data"
  fi
  rm -rf "$work/refused"
done

# Default renders omit gitleaks_config, pre_commit_workflow and private_data_workflow from
# .copier-answers.yml and leave gitleaks-config unset on private-data.yml.
expect "defaults: private-data caller passes runs-on and container only" "runs-on container" \
  "$(yq -r '.jobs."private-data".with | keys | join(" ")' "$work/defaults/.github/workflows/private-data.yml")"
expect "defaults: .copier-answers.yml omits gitleaks_config" "false" \
  "$(yq -r 'has("gitleaks_config")' "$work/defaults/.copier-answers.yml")"
expect "defaults: .copier-answers.yml omits pre_commit_workflow" "false" \
  "$(yq -r 'has("pre_commit_workflow")' "$work/defaults/.copier-answers.yml")"
expect "defaults: .copier-answers.yml omits private_data_workflow" "false" \
  "$(yq -r 'has("private_data_workflow")' "$work/defaults/.copier-answers.yml")"

# private_data_workflow=false omits .github/workflows/private-data.yml for private repositories.
render no-private-data private_data_workflow=false
validate no-private-data
expect "no-private-data: private-data.yml is omitted" "missing" \
  "$([ -e "$work/no-private-data/.github/workflows/private-data.yml" ] && echo present || echo missing)"
expect "no-private-data: .copier-answers.yml records private_data_workflow=false" "false" \
  "$(yq -r '.private_data_workflow' "$work/no-private-data/.copier-answers.yml")"

# gitleaks_config passes the caller config path to private-data.yml, and pre_commit_workflow=false
# omits .github/workflows/pre-commit.yml.
render custom-guard gitleaks_config=.gitleaks.toml pre_commit_workflow=false
validate custom-guard
expect "custom-guard: private-data caller passes gitleaks-config" ".gitleaks.toml" \
  "$(yq -r '.jobs."private-data".with."gitleaks-config"' "$work/custom-guard/.github/workflows/private-data.yml")"
expect "custom-guard: .copier-answers.yml records gitleaks_config" ".gitleaks.toml" \
  "$(yq -r '.gitleaks_config' "$work/custom-guard/.copier-answers.yml")"
expect "custom-guard: pre-commit.yml is omitted" "missing" \
  "$([ -e "$work/custom-guard/.github/workflows/pre-commit.yml" ] && echo present || echo missing)"
expect "custom-guard: .copier-answers.yml records pre_commit_workflow=false" "false" \
  "$(yq -r '.pre_commit_workflow' "$work/custom-guard/.copier-answers.yml")"

# pages_workflow=true renders .github/workflows/pages.yml. With no pages_site_path, it starts on the
# documentation and builds the documentation site. With pages_site_path, it starts on the folder and
# publishes it, and no documentation path or input stays. A folder with the name of a YAML number
# reaches the input as text.
render pages-docs pages_workflow=true
validate pages-docs
render pages-static pages_workflow=true pages_site_path=site
validate pages-static
render pages-number pages_workflow=true pages_site_path=1.10
validate pages-number
pages=.github/workflows/pages.yml
expect "defaults: pages.yml is omitted" "missing" \
  "$([ -e "$work/defaults/$pages" ] && echo present || echo missing)"
expect "pages-docs: the reusable pages workflow" "dan-petty/github-workflows/$pages" \
  "$(uses pages-docs pages.yml | sed 's/@.*//')"
expect "pages-docs: the trigger paths" \
  "README.md ARCHITECTURE.md CONTRIBUTING.md SECURITY.md CHANGELOG.md docs/** $pages" \
  "$(yq -r '.on.push.paths | join(" ")' "$work/pages-docs/$pages")"
expect "pages-docs: the inputs" "deploy project-review-url runs-on container" \
  "$(yq -r '.jobs.pages.with | keys | join(" ")' "$work/pages-docs/$pages")"
expect "pages-docs: .copier-answers.yml omits pages_site_path" "false" \
  "$(yq -r 'has("pages_site_path")' "$work/pages-docs/.copier-answers.yml")"
expect "pages-static: the trigger paths" "site/** $pages" \
  "$(yq -r '.on.push.paths | join(" ")' "$work/pages-static/$pages")"
expect "pages-static: the inputs" "deploy site-path runs-on container" \
  "$(yq -r '.jobs.pages.with | keys | join(" ")' "$work/pages-static/$pages")"
expect "pages-static: the line of the input site-path" "      site-path: site" \
  "$(grep site-path: "$work/pages-static/$pages")"
expect "pages-static: .copier-answers.yml records pages_site_path" "site" \
  "$(yq -r '.pages_site_path' "$work/pages-static/.copier-answers.yml")"
expect "pages-number: the input site-path is text" '!!str 1.10' \
  "$(yq -r '.jobs.pages.with."site-path" | tag + " " + .' "$work/pages-number/$pages")"

# The template refuses an unsafe path of gitleaks_config and pages_site_path (absolute, parent
# traversal or whitespace), and a folder of pages_site_path that gives no trigger path (the root, a
# trailing slash, an empty segment or a glob), on copy and on a stored answer of recopy.
for data in 'gitleaks_config=/etc/gitleaks.toml' 'gitleaks_config=../.gitleaks.toml' \
  'gitleaks_config=a/../.gitleaks.toml' 'gitleaks_config=.gitleaks .toml' \
  'pages_site_path=/site' 'pages_site_path=../site' 'pages_site_path=a/../site' \
  'pages_site_path=my site' 'pages_site_path=.' 'pages_site_path=./site' 'pages_site_path=site/' \
  'pages_site_path=a//site' 'pages_site_path=site/**'; do
  cases=$((cases + 1))
  if copier copy --quiet --defaults --vcs-ref HEAD --data "template_ref=$ref" \
    --data pages_workflow=true --data "$data" "$root" "$work/refused" >"$work/refused.log" 2>&1; then
    echo "FAIL copier refuses $data"
    failures=$((failures + 1))
  elif ! grep -q "The answer ${data%%=*} " "$work/refused.log"; then
    echo "FAIL copier refuses $data: the message of the template is missing"
    tail -n 3 "$work/refused.log" | sed 's/^/     /'
    failures=$((failures + 1))
  else
    echo "ok   copier refuses $data"
  fi
  rm -rf "$work/refused"
done

for stored in custom-guard:gitleaks_config:../.gitleaks.toml pages-static:pages_site_path:../site; do
  IFS=: read -r name answer value <<<"$stored"
  dir="$work/stored-$answer"
  cp -R "$work/$name" "$dir"
  gitq -C "$dir" init --quiet
  gitq -C "$dir" add --all
  gitq -C "$dir" commit --quiet -m "the render of $name"
  sed -i "s|^$answer: .*|$answer: \"$value\"|" "$dir/.copier-answers.yml"
  gitq -C "$dir" commit --quiet --all -m "bad stored $answer"
  cases=$((cases + 1))
  if copier recopy --quiet --skip-answered --defaults --overwrite --vcs-ref HEAD "$dir" \
    >"$work/refused-$answer.log" 2>&1; then
    echo "FAIL refused stored $answer: copier recopy exits 0"
    failures=$((failures + 1))
  elif ! grep -q "The answer $answer " "$work/refused-$answer.log"; then
    echo "FAIL refused stored $answer: the message of the template is missing"
    tail -n 3 "$work/refused-$answer.log" | sed 's/^/     /'
    failures=$((failures + 1))
  else
    echo "ok   refused stored $answer"
  fi
done

# A repository that a release before the questions pre_commit_workflow and private_data_workflow
# rendered takes a later release with `copier update`. Copier renders the old release with the
# _exclude of the new release (copier-org/copier discussion 2345), and there these answers have no
# value. A missing answer keeps the file, as the default true does: else the old render has no
# pre-commit.yml and no private-data.yml, and the update writes conflict markers into both.
branch="$(git -C "$src" branch --show-current)"
gitq -C "$src" checkout --quiet --detach v1.0.0
yq -i 'del(.pre_commit_workflow) | del(.private_data_workflow)
  | ._exclude |= map(select(test("pre_commit_workflow|private_data_workflow") | not))' \
  "$src/copier.yml"
gitq -C "$src" commit --quiet --all -m "a release before the questions"
gitq -C "$src" tag v0.9.0
gitq -C "$src" checkout --quiet "$branch"
check "before: copier copy" copier copy --quiet --defaults --vcs-ref v0.9.0 --data release_flow=true \
  "$src" "$work/before"
gitq -C "$work/before" init --quiet
gitq -C "$work/before" add --all
gitq -C "$work/before" commit --quiet -m "the render of v0.9.0"
check "before: copier update" copier update --quiet --skip-answered --defaults --vcs-ref v1.1.0 \
  "$work/before"
expect "before: no conflict" "" "$(conflicts "$work/before")"
expect "before: each file of the template is the render of v1.1.0" "" "$(owned "$work/before")"

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
