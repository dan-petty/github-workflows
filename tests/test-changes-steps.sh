#!/usr/bin/env bash
# The check of the two scripts of .github/workflows/changes.yml, with no runner and no network: the
# step `mode` (which source gives the changed files) and the step `result` (which turns the outputs of
# dorny/paths-filter into one JSON object). The test reads the scripts from the workflow, so it runs the
# text that a caller gets. It needs yq and jq. Run it from the repository root:
# `mise exec -- tests/test-changes-steps.sh`.
set -euo pipefail

workflow=".github/workflows/changes.yml"
step() { yq -r ".jobs.changes.steps[] | select(.id == \"$1\") | .run" "$workflow"; }
mode_script="$(step mode)"
result_script="$(step result)"

failures=0
check() { # NAME WANT GOT
  if [ "$2" = "$3" ]; then
    echo "ok   $1: $3"
  else
    echo "FAIL $1: got '$3', want '$2'"
    failures=$((failures + 1))
  fi
}

# The scripts write to $GITHUB_OUTPUT, so the test points it at stdout and reads the lines it needs.
mode_of() { # EVENT REF_TYPE ALL_WHEN_NOT_PULL_REQUEST FETCH_DEPTH
  env EVENT="$1" REF_TYPE="$2" ALL_WHEN_NOT_PULL_REQUEST="$3" FETCH_DEPTH="$4" GITHUB_OUTPUT=/dev/stdout \
    bash -e -c "$mode_script" | grep -E '^(mode|depth)=' | paste -sd ' ' -
}

check "pull request" "mode=api depth=1" "$(mode_of pull_request branch false 20)"
check "pull request target" "mode=api depth=1" "$(mode_of pull_request_target branch false 20)"
check "push" "mode=git depth=20" "$(mode_of push branch false 20)"
check "push, depth 0" "mode=git depth=0" "$(mode_of push branch false 0)"
check "merge group" "mode=git depth=20" "$(mode_of merge_group branch false 20)"
check "push with all" "mode=all depth=1" "$(mode_of push branch true 20)"
check "merge group with all" "mode=all depth=1" "$(mode_of merge_group branch true 20)"
check "push of a tag" "mode=all depth=1" "$(mode_of push tag false 20)"
check "manual run" "mode=all depth=1" "$(mode_of workflow_dispatch branch false 20)"
check "schedule" "mode=all depth=1" "$(mode_of schedule branch false 20)"
check "pull request with all" "mode=api depth=1" "$(mode_of pull_request branch true 20)"

result_of() { # MODE OUTPUTS
  env MODE="$1" OUTPUTS="$2" GITHUB_OUTPUT=/dev/stdout bash -e -c "$result_script" | grep '^changes=' | head -n 1
}

outputs='{"changes":"[\"k8s\"]","k8s":"true","k8s_count":"2","private-data":"false","private-data_count":"0"}'
check "git: a name with a hyphen, the list dropped" 'changes={"k8s":true,"private-data":false}' "$(result_of git "$outputs")"
check "api" 'changes={"k8s":true,"private-data":false}' "$(result_of api "$outputs")"
check "all: each filter true" 'changes={"k8s":true,"private-data":true}' "$(result_of all "$outputs")"
check "no filter matches" 'changes={"k8s":false}' "$(result_of git '{"changes":"[]","k8s":"false","k8s_count":"0"}')"

# A filter named changes would overwrite the list of the action, so the step must fail.
if result_of git '{"changes":"true","changes_count":"1","k8s":"true","k8s_count":"1"}' >/dev/null 2>&1; then
  check "a filter named changes fails" "exit 1" "exit 0"
else
  check "a filter named changes fails" "exit 1" "exit 1"
fi

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed" >&2
  exit 1
fi
