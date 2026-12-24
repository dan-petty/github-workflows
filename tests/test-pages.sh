#!/usr/bin/env bash
# The check of the reusable workflow .github/workflows/pages.yml (#263), with no runner and no
# network. The workflow builds a Vue 3, Hummingbird, and OpenUI GitHub Pages site via
# `devops docs site build --renderer vue` and verifies the generated output, or it takes the static
# site of the caller (#314). It uploads and deploys to GitHub Pages only when the input `deploy` is
# true. The test runs the scripts of the steps `static` and `verify` in a temporary folder, so it runs
# the text that a caller gets. It needs yq and actionlint. Run it from the repository root:
# `tests/test-pages.sh`.
# The expressions of a workflow are text, so the single quotes of this file are right.
# shellcheck disable=SC2016
set -euo pipefail

workflow=".github/workflows/pages.yml"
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

check "trigger" "workflow_call" "$(yq -r '.on | keys | join(",")' "$workflow")"
check "workflow permissions" "{}" "$(yq -o=json -I=0 '.permissions' "$workflow")"
check "jobs" "build,deploy" "$(yq -r '.jobs | keys | sort | join(",")' "$workflow")"
check "build permissions" '{"contents":"read"}' "$(yq -o=json -I=0 '.jobs.build.permissions' "$workflow")"
check "deploy permissions" '{"pages":"write","id-token":"write"}' \
  "$(yq -o=json -I=0 '.jobs.deploy.permissions' "$workflow")"
check "build timeout" "true" "$(yq -r '.jobs.build.["timeout-minutes"] > 0' "$workflow")"
check "deploy timeout" "true" "$(yq -r '.jobs.deploy.["timeout-minutes"] > 0' "$workflow")"
check "build runner" "\${{ inputs.runs-on || 'ubuntu-26.04' }}" "$(yq -r '.jobs.build.["runs-on"]' "$workflow")"
check "deploy gate" '${{ inputs.deploy }}' "$(yq -r '.jobs.deploy.if' "$workflow")"
check "deploy needs" "build" "$(yq -r '.jobs.deploy.needs' "$workflow")"
check "deploy environment" "github-pages" "$(yq -r '.jobs.deploy.environment.name' "$workflow")"

# The build job container expression matches pre-commit.yml (same tag and digest).
check "build container" "$(yq -r '.jobs[].container' .github/workflows/pre-commit.yml)" \
  "$(yq -r '.jobs.build.container' "$workflow")"

# Inputs.
check "input names" \
  "build-command,container,deploy,devops-cli-ref,project-review-url,runs-on,site-path,site-title,strict" \
  "$(yq -r '.on.workflow_call.inputs | keys | sort | join(",")' "$workflow")"
check "input container type" "boolean" "$(yq -r '.on.workflow_call.inputs.container.type' "$workflow")"
check "input container default" "true" "$(yq -r '.on.workflow_call.inputs.container.default' "$workflow")"
check "input deploy type" "boolean" "$(yq -r '.on.workflow_call.inputs.deploy.type' "$workflow")"
check "input deploy default" "false" "$(yq -r '.on.workflow_call.inputs.deploy.default' "$workflow")"
check "input strict type" "boolean" "$(yq -r '.on.workflow_call.inputs.strict.type' "$workflow")"
check "input strict default" "true" "$(yq -r '.on.workflow_call.inputs.strict.default' "$workflow")"
check "input devops-cli-ref default" "main" "$(yq -r '.on.workflow_call.inputs."devops-cli-ref".default' "$workflow")"
for input in build-command site-path; do
  check "input $input type" "string" \
    "$(input="$input" yq -r '.on.workflow_call.inputs[strenv(input)].type' "$workflow")"
  check "input $input default" "" \
    "$(input="$input" yq -r '.on.workflow_call.inputs[strenv(input)].default' "$workflow")"
done

# Build steps order.
check "build step order" "checkout,static,build,verify,upload" \
  "$(yq -r '[.jobs.build.steps[] | .id // ""] | join(",")' "$workflow")"

# Every action is pinned to a 40-char commit SHA with release tag comment.
uses="$(grep -E '^ +uses: ' "$workflow" | sed -E 's/^ +uses: //')"
check "actions" "actions/checkout,actions/deploy-pages,actions/upload-pages-artifact" \
  "$(sed -E 's/@.*//' <<<"$uses" | sort | paste -sd, -)"
while IFS= read -r line; do
  if [[ "$line" =~ ^actions/[a-z-]+@[0-9a-f]{40}\ #\ v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    check "pin ${line%%@*}" "pinned" "pinned"
  else
    check "pin ${line%%@*}" "pinned" "$line"
  fi
done <<<"$uses"

check "checkout credentials" "false" \
  "$(yq -r '.jobs.build.steps[] | select(.id == "checkout") | .with."persist-credentials"' "$workflow")"
check "upload gate" '${{ inputs.deploy }}' \
  "$(yq -r '.jobs.build.steps[] | select(.id == "upload") | .if' "$workflow")"
check "upload path" "\${{ inputs.site-path || '.data/site-src/site' }}" \
  "$(yq -r '.jobs.build.steps[] | select(.id == "upload") | .with.path' "$workflow")"

# One of the two builds runs. A call with one of the inputs of the static site runs only the step
# static, and a call with none of them runs only the documentation build and its check.
step() { id="$1" yq -r '.jobs.build.steps[] | select(.id == strenv(id))'" | $2" "$workflow"; }
check "static gate" "\${{ inputs.site-path != '' || inputs.build-command != '' }}" "$(step static .if)"
check "build gate" "\${{ inputs.site-path == '' && inputs.build-command == '' }}" "$(step build .if)"
check "verify gate" "\${{ inputs.site-path == '' && inputs.build-command == '' }}" "$(step verify .if)"
check "static keys" "name,id,if,timeout-minutes,shell,env,run" "$(step static 'keys | join(",")')"
check "static inputs" '{"SITE_PATH":"${{ inputs.site-path }}","BUILD_COMMAND":"${{ inputs.build-command }}"}' \
  "$(yq -o=json -I=0 '.jobs.build.steps[] | select(.id == "static") | .env' "$workflow")"

# The script of the step static, in a caller repository with a finished site and a script that makes one.
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/site" "$work/empty"
echo '<!doctype html>' >"$work/site/index.html"
printf 'mkdir -p out && echo built >out/index.html\n' >"$work/make-site.sh"
static_script="$(step static .run)"
static() { # SITE_PATH BUILD_COMMAND: prints the exit code and the title of the error
  local status=0 log
  log="$(cd "$work" && env SITE_PATH="$1" BUILD_COMMAND="$2" bash -c "$static_script" 2>&1)" || status=$?
  echo "$status$(sed -nE 's/^::error title=([^:]+)::.*/ \1/p' <<<"$log")"
}
check "a finished site" "0" "$(static site '')"
check "the root folder with no index.html" "1 No index.html" "$(static . '')"
check "a folder with no index.html" "1 No index.html" "$(static empty '')"
check "a folder that does not exist" "1 No index.html" "$(static missing '')"
check "a command and no folder" "1 No site folder" "$(static '' 'bash make-site.sh')"
check "a command with no folder does not run" "no" "$([ -e "$work/out" ] && echo yes || echo no)"
check "a command makes the folder" "0" "$(static out 'bash make-site.sh')"
check "the site of the command" "built" "$(cat "$work/out/index.html")"
check "a command that fails" "3" "$(static site 'exit 3')"
check "a command with a failed first line" "1" "$(static site $'false\ntrue')"
check "a command with a failed pipe" "1" "$(static site 'false | true')"
check "a command with an unset variable" "1" "$(static site 'echo "$UNSET_NAME"')"

# Inputs flow to run steps only through env, never via inline expressions.
check "run lines with an expression" "0" \
  "$(yq -r '[.jobs[].steps[].run // "" | select(test("\\$\\{\\{"))] | length' "$workflow")"

# The script of the step verify, with a complete documentation site and with one defect at a time.
verify_script="$(step verify .run)"
docs="$work/docs/.data/site-src/site"
mkdir -p "$docs/assets/ui"
touch "$docs"/{index.html,.nojekyll,search-index.json} "$docs"/assets/ui/devops-ui.{css,iife.js}
verify() { (cd "$work/docs" && bash -c "$verify_script") >/dev/null 2>&1 && echo 0 || echo "$?"; }
check "a complete documentation site" "0" "$(verify)"
for file in index.html .nojekyll search-index.json assets/ui/devops-ui.css assets/ui/devops-ui.iife.js; do
  mv "$docs/$file" "$work/away"
  check "a documentation site with no $file" "1" "$(verify)"
  mv "$work/away" "$docs/$file"
done
touch "$docs/page.md"
check "a documentation site with a Markdown file" "1" "$(verify)"

actionlint_status=0
actionlint "$workflow" >/dev/null || actionlint_status=$?
check "actionlint exit" "0" "$actionlint_status"

[ "$failures" -eq 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "all checks passed"
