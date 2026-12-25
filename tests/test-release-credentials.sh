#!/usr/bin/env bash
# The check of the step `Check the credentials of the release App` of .github/workflows/release.yml,
# with no runner and no network. The message must name the command that writes the missing credential,
# and no other one. The test reads the script from the workflow, so it runs the text that a caller
# gets. It needs yq. Run it from the repository root: `tests/test-release-credentials.sh`.
set -euo pipefail

workflow=".github/workflows/release.yml"
step_script=$(yq -r '.jobs.release-please.steps[] |
  select(.name == "Check the credentials of the release App") | .run' "$workflow")
if [ -z "$step_script" ]; then
  echo "FAIL the workflow holds no step Check the credentials of the release App" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

failures=0
check() { # NAME HAS_CLIENT_ID HAS_PRIVATE_KEY WANT_STATUS WANT_COMMANDS
  local status=0 output commands
  : >"$work/summary"
  output=$(env HAS_CLIENT_ID="$2" HAS_PRIVATE_KEY="$3" GITHUB_REPOSITORY=owner/example \
    GITHUB_STEP_SUMMARY="$work/summary" bash -e -c "$step_script") || status=$?
  # The commands of the message, in their order.
  commands=$(grep -oE 'devops tf converge|devops repos onboard [^ ]+ --confirm --only [0-9,]*[0-9]' \
    <<<"$output" | paste -sd ';' || true)
  if [ "$status" = "$4" ] && [ "$commands" = "$5" ]; then
    echo "ok   $1: exit $status, '$commands'"
  else
    echo "FAIL $1: got exit $status and '$commands', want exit $4 and '$5'"
    failures=$((failures + 1))
  fi
  # The summary of the run holds the same message as the annotation.
  if [ "$status" -ne 0 ] && [ "$(sed -n 's/^> The /The /p' "$work/summary")" != "${output#*::*::}" ]; then
    echo "FAIL $1: the summary does not hold the message of the annotation"
    failures=$((failures + 1))
  fi
}

seal='devops repos onboard owner/example --confirm --only 6'
check "both credentials" true true 0 ""
check "no variable" false true 1 "devops tf converge"
check "no secret" true false 1 "$seal"
check "no credential: the root is first" false false 1 "devops tf converge;$seal"

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed" >&2
  exit 1
fi
