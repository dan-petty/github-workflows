#!/usr/bin/env bash
# The check of the reusable workflow .github/workflows/pages.yml (#263), with no runner and no
# network. The workflow builds a Vue 3, Hummingbird, and OpenUI GitHub Pages site via
# `devops docs site build --renderer vue`, verifies the generated output, and uploads and deploys
# to GitHub Pages only when the input `deploy` is true. It needs yq and actionlint. Run it from
# the repository root: `tests/test-pages.sh`.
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
check "input names" "container,deploy,devops-cli-ref,project-review-url,runs-on,site-title,strict" \
  "$(yq -r '.on.workflow_call.inputs | keys | sort | join(",")' "$workflow")"
check "input container type" "boolean" "$(yq -r '.on.workflow_call.inputs.container.type' "$workflow")"
check "input container default" "true" "$(yq -r '.on.workflow_call.inputs.container.default' "$workflow")"
check "input deploy type" "boolean" "$(yq -r '.on.workflow_call.inputs.deploy.type' "$workflow")"
check "input deploy default" "false" "$(yq -r '.on.workflow_call.inputs.deploy.default' "$workflow")"
check "input strict type" "boolean" "$(yq -r '.on.workflow_call.inputs.strict.type' "$workflow")"
check "input strict default" "true" "$(yq -r '.on.workflow_call.inputs.strict.default' "$workflow")"
check "input devops-cli-ref default" "main" "$(yq -r '.on.workflow_call.inputs."devops-cli-ref".default' "$workflow")"

# Build steps order.
check "build step order" "checkout,build,verify,upload" \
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
check "upload path" ".data/site-src/site" \
  "$(yq -r '.jobs.build.steps[] | select(.id == "upload") | .with.path' "$workflow")"

# Inputs flow to run steps only through env, never via inline expressions.
check "run lines with an expression" "0" \
  "$(yq -r '[.jobs[].steps[].run // "" | select(test("\\$\\{\\{"))] | length' "$workflow")"

actionlint_status=0
actionlint "$workflow" >/dev/null || actionlint_status=$?
check "actionlint exit" "0" "$actionlint_status"

[ "$failures" -eq 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "all checks passed"
