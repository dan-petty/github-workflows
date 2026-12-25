#!/usr/bin/env bash
# The check of the reusable workflow .github/workflows/generated-files.yml (#337), with no runner and
# no network. The job Build runs a make target of the caller with no token, and the job Commit commits
# the files of its artifact with the token of a GitHub App. The test runs the scripts of the steps in a
# scratch clone whose remote is a bare repository, so it runs the text that a caller gets. A command
# `gh` of the test answers the request for the bot user of the App. It needs yq, git and make. Run it
# from the repository root: `tests/test-generated-files.sh`.
# The expressions of a workflow are text, so the single quotes of this file are right.
# shellcheck disable=SC2016
set -euo pipefail

workflow=".github/workflows/generated-files.yml"
failures=0
check() { # NAME WANT GOT
  if [ "$2" = "$3" ]; then
    echo "ok   $1: $3"
  else
    echo "FAIL $1: got '$3', want '$2'"
    failures=$((failures + 1))
  fi
}

if [ ! -f "$workflow" ]; then
  echo "FAIL $workflow does not exist"
  exit 1
fi

step() { # JOB STEP EXPRESSION
  job="$1" id="$2" yq -r '.jobs[strenv(job)].steps[] | select(.id == strenv(id)) | '"$3" "$workflow"
}

check "trigger" "workflow_call" "$(yq -r '.on | keys | join(",")' "$workflow")"
check "workflow permissions" "{}" "$(yq -o=json -I=0 '.permissions' "$workflow")"
check "jobs" "build,commit" "$(yq -r '.jobs | keys | join(",")' "$workflow")"
check "commit needs" "build" "$(yq -r '.jobs.commit.needs' "$workflow")"
for job in build commit; do
  export job
  check "$job permissions" '{"contents":"read"}' \
    "$(yq -o=json -I=0 '.jobs[strenv(job)].permissions' "$workflow")"
  check "$job runner" "\${{ inputs.runs-on || 'ubuntu-26.04' }}" \
    "$(yq -r '.jobs[strenv(job)]."runs-on"' "$workflow")"
  check "$job checkout credentials" "false" "$(step "$job" checkout '.with."persist-credentials"')"
  # The files are the build of the commit that gets them, not of its merge with main.
  check "$job checkout ref" '${{ github.event.pull_request.head.sha }}' \
    "$(step "$job" checkout '.with.ref')"
  check "$job checkout count" "1" \
    "$(yq -r '[.jobs[strenv(job)].steps[] | select(.uses // "" | test("^actions/checkout@"))] | length' "$workflow")"
done

check "input names" "app-client-id,build-target,commit-message,container,path,runs-on" \
  "$(yq -r '.on.workflow_call.inputs | keys | sort | join(",")' "$workflow")"
for input in app-client-id build-target commit-message path; do
  export input
  check "input $input" "string true" \
    "$(yq -r '.on.workflow_call.inputs[strenv(input)] | .type + " " + (.required | tostring)' "$workflow")"
done
check "secrets" '{"APP_PRIVATE_KEY":true}' \
  "$(yq -o=json -I=0 '.on.workflow_call.secrets | map_values(.required)' "$workflow")"

# The trust limit. The job that runs package code reads no secret and no token, and the job that has
# the token runs no package code.
secret_reads() { # JOB: the count of the lines that read a secret or a token
  job="$1" yq '.jobs[strenv(job)]' "$workflow" |
    grep -cE 'secrets\.|github\.token|steps\.app|GH_TOKEN|GITHUB_TOKEN' || true
}
check "secret reads of the job Build" "0" "$(secret_reads build)"
check "steps of the job Commit that run a build tool" "" \
  "$(yq -r '.jobs.commit.steps[].run // ""' "$workflow" | grep -E '(^|[^a-z-])(make|npm|npx|node|yarn|pnpm|uv|pip)( |$)' || true)"
# Each value of the file counts, so a key in an `env` of the workflow or of a job is one place too many.
# GitHub reads a name in an expression in each case, and with a dot or with brackets.
places() { # PATTERN: the path of each value that holds it
  pattern="$1" yq -r '.. | select(tag == "!!str") | select(test(strenv(pattern))) | path | join(".")' "$workflow" | paste -sd, -
}
check "places of the App key" "jobs.commit.steps.4.with.private-key" "$(places '(?i)\$\{\{[^}]*\bsecrets\b')"
check "places of the App token" "jobs.commit.steps.5.env.GH_TOKEN" "$(places '(?i)\$\{\{[^}]*\bsteps\b[^}]*token')"
check "places of the job token" "" "$(places "(?i)GITHUB_TOKEN|\\$\\{\\{[^}]*\\bgithub *(\\)|[.[][ '\"]*token)")"
check "permissions of the App token" "permission-contents=write" \
  "$(step commit app '.with | to_entries[] | select(.key | test("^permission-")) | .key + "=" + .value' | paste -sd, -)"
check "build step order" "checkout,check,build,upload" \
  "$(yq -r '[.jobs.build.steps[].id] | join(",")' "$workflow")"
# Nothing of the artifact is new for git when the token exists: the step stage ran before.
for id in app commit; do
  check "step $id runs only for a change" "\${{ steps.stage.outputs.changed == 'true' }}" "$(step commit "$id" .if)"
done
check "commit step order" "checkout,remove,download,stage,app,commit" \
  "$(yq -r '[.jobs.commit.steps[].id] | join(",")' "$workflow")"

# One artifact goes from one job to the other. Hidden files are in it: else the job Commit would delete
# each hidden file of the folder.
check "artifact name" "$(step build upload .with.name)" "$(step commit download .with.name)"
check "upload path" '${{ inputs.path }}' "$(step build upload .with.path)"
check "download path" '${{ inputs.path }}' "$(step commit download .with.path)"
check "upload of no file" "error" "$(step build upload '.with."if-no-files-found"')"
check "upload of hidden files" "true" "$(step build upload '.with."include-hidden-files"')"
check "artifact days" "1" "$(step build upload '.with."retention-days"')"

# Every action has a pin to a commit, and no script holds an expression.
while IFS= read -r line; do
  if [[ "$line" =~ ^actions/[a-z-]+@[0-9a-f]{40}\ #\ v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    check "pin ${line%%@*}" "pinned" "pinned"
  else
    check "pin ${line%%@*}" "pinned" "$line"
  fi
done < <(grep -E '^ +uses: ' "$workflow" | sed -E 's/^ +uses: //')
check "expressions in the scripts" "0" "$(yq -r '.jobs[].steps[].run // ""' "$workflow" | grep -c -F '${{' || true)"

# The scratch repository: a remote, a clone with the folder static/, and the command gh of the test.
work="$(mktemp -d)"
trap 'rm -rf -- "${work:?}"' EXIT
export HOME="$work/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$work/bin"
cat >"$work/bin/gh" <<'GH'
#!/usr/bin/env bash
[ "$*" = "api /users/example-bot%5Bbot%5D --jq .id" ] || { echo "unexpected request: $*" >&2; exit 1; }
[ "$GH_TOKEN" = "app-token-value" ] || { echo "no token" >&2; exit 1; }
echo 424242
GH
chmod +x "$work/bin/gh"

setup() { # makes $work/remote.git and the clone $work/repo at the head of the branch renovate/example
  rm -rf -- "${work:?}/remote.git" "${work:?}/repo" "${work:?}/seed" "${work:?}/outside"
  git init -q --bare -b main "$work/remote.git"
  git init -q -b renovate/example "$work/seed"
  (
    cd "$work/seed"
    mkdir -p static/sub outside 'glob*' '~'
    touch 'glob*/file' './~/file'
    printf 'old\n' >static/app.js
    printf 'gone\n' >static/sub/gone.js
    printf 'keep\n' >static/.nojekyll
    printf '#!/bin/sh\n' >static/run.sh
    chmod +x static/run.sh
    printf 'source\n' >outside/source.js
    printf '*.map\n' >.gitignore
    ln -s ../outside link
    printf 'files:\n\tprintf new > static/app.js\nfail:\n\texit 3\n' >Makefile
    git add -A
    git -c user.name=seed -c user.email=seed@example.com commit -q -m seed
    git push -q "$work/remote.git" renovate/example
  )
  git clone -q -b renovate/example "$work/remote.git" "$work/repo"
}
run() { # JOB STEP [NAME=VALUE]...: runs the script of a step in the clone. Sets $status and $log
  local job="$1" id="$2" script
  shift 2
  script="$(step "$job" "$id" .run)"
  status=0
  : >"$work/output"
  log="$(cd "$work/repo" && env PATH="$work/bin:$PATH" GITHUB_OUTPUT="$work/output" TARGET_PATH=static "$@" \
    bash -euo pipefail -c "$script" 2>&1)" || status=$?
}
commit() { # runs the steps stage and commit as the job does. $staged holds the output of stage
  # The message has the blank lines and spaces of a YAML block, which git removes.
  run commit stage
  staged="$(cat "$work/output")"
  [ "$status" = 0 ] && [ "$staged" = "changed=true" ] || return 0
  run commit commit GH_TOKEN=app-token-value APP_SLUG=example-bot BRANCH=renovate/example \
    COMMIT_MESSAGE=$'chore: build the files\n\n\nMade by the workflow. \n'
}
remote() { git -C "$work/remote.git" "$@"; }

check "shell of each script" "bash" \
  "$(yq -r '.jobs[].steps[] | select(has("run")) | .shell' "$workflow" | sort -u | paste -sd, -)"

# The path. The job Commit deletes the entries of the folder, so a path that is not a folder inside the
# repository ends the job Build before the job Commit starts.
setup
for path in static static/sub; do
  run build check BRANCH=renovate/example TARGET_PATH="$path"
  check "path '$path'" "0" "$status"
done
for path in "" . .. / /tmp ../remote.git static/.. static/../outside ./static static/ static//sub \
  .git .git/hooks "static/*" "glob*" "~" link missing "static outside" -r Makefile; do
  run build check BRANCH=renovate/example TARGET_PATH="$path"
  check "path '$path'" "1 title" "$status $(grep -o -m1 'title' <<<"$log" || true)"
done

# The build.
run build build BUILD_TARGET=files
check "make target" "0 new" "$status $(cat "$work/repo/static/app.js")"
run build build BUILD_TARGET=fail
check "make target that fails" "failure" "$([ "$status" -ne 0 ] && echo failure || echo "$status")"

# The build changed a file and no longer writes another file. A download keeps no mode of a file, so
# the script static/run.sh stays executable in git.
setup
run commit remove
check "remove" "0 0" "$status $(find "$work/repo/static" -mindepth 1 | wc -l)"
check "remove keeps the other folders" "source" "$(cat "$work/repo/outside/source.js")"
printf 'new\n' >"$work/repo/static/app.js"
printf 'keep\n' >"$work/repo/static/.nojekyll"
printf '#!/bin/sh\n' >"$work/repo/static/run.sh"
printf 'map\n' >"$work/repo/static/app.js.map" # .gitignore holds *.map
printf 'other\n' >"$work/repo/outside/source.js"
commit
check "commit" "0" "$status"
check "files of the commit" "M static/app.js,A static/app.js.map,D static/sub/gone.js" \
  "$(remote show --name-status --format= renovate/example | tr '\t' ' ' | paste -sd, -)"
check "message of the commit" "chore: build the files||Made by the workflow." \
  "$(remote log -1 --format=%B renovate/example | sed '/^$/d;1s/$/||/' | tr -d '\n')"
bot="example-bot[bot] <424242+example-bot[bot]@users.noreply.github.com>"
check "author and committer" "$bot,$bot" \
  "$(remote log -1 --format='%an <%ae>,%cn <%ce>' renovate/example)"
check "branches of the remote" "renovate/example" "$(remote for-each-ref --format='%(refname:short)')"

# The token is in no file of .git, in no remote URL and in no log line. The runner reads the line
# ::add-mask:: as a command and prints no value.
encoded="$(printf 'x-access-token:app-token-value' | base64 -w0)"
check "token in .git" "" "$(grep -rlF -e app-token-value -e "$encoded" "$work/repo/.git" || true)"
check "token in the log" "" \
  "$(grep -v '^::add-mask::' <<<"$log" | grep -F -e app-token-value -e "$encoded" || true)"
check "mask of the encoded token" "::add-mask::$encoded" "$(grep '^::add-mask::' <<<"$log")"

# A second run on the new head builds the same files and commits nothing, so the push starts no loop.
before="$(remote rev-parse renovate/example)"
git -C "$work/repo" checkout -q -- outside
run commit remove
for file in app.js app.js.map .nojekyll run.sh; do
  git -C "$work/repo" show "HEAD:static/$file" >"$work/repo/static/$file"
done
commit
check "second run" "0 changed=false $before" "$status $staged $(remote rev-parse renovate/example)"

# A build that gives other files for the same commit would make a commit in each run, with no end. The
# run on the commit of the workflow itself stops it.
printf 'another\n' >"$work/repo/static/app.js"
commit
check "a build that differs each time" "1 Build is not reproducible $before" \
  "$status $(grep -o 'Build is not reproducible' <<<"$log" || true) $(remote rev-parse renovate/example)"

# A branch that moved during the run keeps its commit: the push is no force push.
setup
git -C "$work/seed" -c user.name=seed -c user.email=seed@example.com commit -q --allow-empty -m moved
git -C "$work/seed" push -q "$work/remote.git" renovate/example
moved="$(remote rev-parse renovate/example)"
printf 'new\n' >"$work/repo/static/app.js"
commit
check "a branch that moved" "failure $moved" \
  "$([ "$status" -ne 0 ] && echo failure || echo "$status") $(remote rev-parse renovate/example)"

# Another event than pull_request gives no branch, and the job Build ends before the build.
setup
run build check BRANCH= TARGET_PATH=static
check "no pull request" "1 title" "$status $(grep -o -m1 'title' <<<"$log" || true)"

# The package code can put a repository into the artifact. git add would record it as a submodule, and
# a later git command would read its config, which can name a program to run. The step ends before git
# reads the folder, and the config of the nested repository runs nothing.
for name in .git .GIT; do
  setup
  nested="$work/repo/static/nested"
  git init -q "$nested"
  git -C "$nested" -c user.name=x -c user.email=x@example.com commit -q --allow-empty -m nested
  git -C "$nested" config core.fsmonitor "touch $work/ran; false"
  [ "$name" = .git ] || mv "$nested/.git" "$nested/$name"
  printf 'new\n' >"$work/repo/static/app.js"
  before="$(remote rev-parse renovate/example)"
  commit
  check "a repository $name in the artifact" "1 title $before" \
    "$status $(grep -o -m1 'title' <<<"$log" || true) $(remote rev-parse renovate/example)"
  check "a repository $name runs nothing" "no" "$([ -e "$work/ran" ] && echo yes || echo no)"
done
setup
printf 'gitdir: ../../.git\n' >"$work/repo/static/.git"
commit
check "a file .git in the artifact" "1 title" "$status $(grep -o -m1 'title' <<<"$log" || true)"

if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
