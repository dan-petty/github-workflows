#!/usr/bin/env bash
# The check of the reusable workflow .github/workflows/ghcr-retention.yml (#167), with no runner and
# no network. The workflow runs dataaxiom/ghcr-cleanup-action on the packages of its caller. The test
# checks the trigger, the inputs, the pin of the action, the permissions and the map of each input to
# the action input of the same name, and runs actionlint on the file. It needs yq and actionlint. Run
# it from the repository root: `tests/test-ghcr-retention.sh`.
# The expressions of a workflow are text, so the single quotes of this file are right.
# shellcheck disable=SC2016
set -euo pipefail

workflow=".github/workflows/ghcr-retention.yml"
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
check "jobs" "1" "$(yq -r '.jobs | length' "$workflow")"
check "job permissions" '{"packages":"write"}' "$(yq -o=json -I=0 '.jobs[].permissions' "$workflow")"
check "job timeout" "true" "$(yq -r '.jobs[].["timeout-minutes"] > 0' "$workflow")"

check "input packages type" "string" "$(yq -r '.on.workflow_call.inputs.packages.type' "$workflow")"
check "input packages required" "true" "$(yq -r '.on.workflow_call.inputs.packages.required' "$workflow")"
for name in delete-tags exclude-tags older-than runs-on; do
  check "input $name type" "string" "$(yq -r ".on.workflow_call.inputs.\"$name\".type" "$workflow")"
  check "input $name default" "" "$(yq -r ".on.workflow_call.inputs.\"$name\".default" "$workflow")"
  check "input $name required" "false" "$(yq -r ".on.workflow_call.inputs.\"$name\".required // false" "$workflow")"
done
for name in delete-untagged delete-orphaned-images delete-ghost-images dry-run; do
  check "input $name type" "boolean" "$(yq -r ".on.workflow_call.inputs.\"$name\".type" "$workflow")"
  check "input $name default" "false" "$(yq -r ".on.workflow_call.inputs.\"$name\".default" "$workflow")"
  check "input $name required" "false" "$(yq -r ".on.workflow_call.inputs.\"$name\".required // false" "$workflow")"
done
check "input names" \
  "delete-ghost-images,delete-orphaned-images,delete-tags,delete-untagged,dry-run,exclude-tags,older-than,packages,runs-on" \
  "$(yq -r '.on.workflow_call.inputs | keys | sort | join(",")' "$workflow")"

# Renovate updates the pin of the action: a commit SHA with the version in a comment.
check "one step" "1" "$(yq -r '.jobs[].steps | length' "$workflow")"
uses="$(grep -E '^ +uses: ' "$workflow" | sed -E 's/^ +uses: //')"
if [[ "$uses" =~ ^dataaxiom/ghcr-cleanup-action@[0-9a-f]{40}\ #\ v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  check "action pin" "pinned" "pinned"
else
  check "action pin" "pinned" "$uses"
fi

# Each workflow input goes to the action input of the same name.
for name in packages delete-tags exclude-tags older-than delete-untagged delete-orphaned-images \
  delete-ghost-images dry-run; do
  check "action input $name" '${{ inputs.'"$name"' }}' "$(yq -r ".jobs[].steps[0].with.\"$name\"" "$workflow")"
done
check "action token" '${{ github.token }}' "$(yq -r '.jobs[].steps[0].with.token' "$workflow")"
check "action input names" \
  "delete-ghost-images,delete-orphaned-images,delete-tags,delete-untagged,dry-run,exclude-tags,older-than,packages,token" \
  "$(yq -r '.jobs[].steps[0].with | keys | sort | join(",")' "$workflow")"

actionlint_status=0
actionlint "$workflow" >/dev/null || actionlint_status=$?
check "actionlint exit" "0" "$actionlint_status"

[ "$failures" -eq 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "all checks passed"
