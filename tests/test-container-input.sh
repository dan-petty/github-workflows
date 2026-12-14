#!/usr/bin/env bash
# The check of the input `container` of .github/workflows/ansible.yml and k8s-validate.yml (#206),
# with no runner and no network. A caller whose runner is already the devtools image passes
# `container: false`, so the job runs on that runner and not in a second container. The default is
# `true`, so a caller that passes no input gets the container as before. The test needs yq. Run it
# from the repository root: `tests/test-container-input.sh`. It also needs jq.
set -euo pipefail

failures=0
check() { # NAME WANT GOT
  if [ "$2" = "$3" ]; then
    echo "ok   $1: $3"
  else
    echo "FAIL $1: got '$3', want '$2'"
    failures=$((failures + 1))
  fi
}

# The expression that turns the image on or off. Renovate reads the image in it through the regex
# manager of .github/renovate.json, so the image keeps its tag and its digest.
pattern="^\\$\\{\\{ inputs\\.container && 'ghcr\\.io/dan-petty/devtools:[0-9.]+@sha256:[0-9a-f]{64}' \\|\\| '' \\}\\}$"

for file in ansible k8s-validate pr-title pre-commit private-data; do
  workflow=".github/workflows/$file.yml"
  check "$file input type" "boolean" "$(yq -r '.on.workflow_call.inputs.container.type' "$workflow")"
  check "$file input default" "true" "$(yq -r '.on.workflow_call.inputs.container.default' "$workflow")"
  check "$file input required" "false" "$(yq -r '.on.workflow_call.inputs.container.required // false' "$workflow")"
  while IFS=$'\t' read -r job value; do
    if [[ "$value" =~ $pattern ]]; then
      check "$file job $job container" "expression" "expression"
    else
      check "$file job $job container" "expression" "$value"
    fi
  done < <(yq -r '.jobs | to_entries[] | select(.value.container != null) | [.key, (.value.container | tostring)] | @tsv' "$workflow")
  check "$file jobs with a container" "$(yq -r '.jobs | length' "$workflow")" \
    "$(yq -r '[.jobs[] | select(.container != null)] | length' "$workflow")"
done

# Renovate reads the image of the expression through the regex manager of .github/renovate.json, and
# the rule fix(deps) covers that manager, so a new image makes a release for the callers.
renovate=".github/renovate.json"
for file in ansible k8s-validate pr-title pre-commit private-data; do
  line="$(grep -E '^    container: ' ".github/workflows/$file.yml" | head -1)"
  got="$(jq -r --arg line "$line" '
    [.customManagers[] | select(.customType == "regex") | .matchStrings[]] as $patterns
    | [$patterns[] as $pattern | ($line | capture($pattern)? // empty)]
    | if length == 1 then .[0] | [.depName, .currentValue, (.currentDigest | length | tostring)] | join(" ") else "matches: \(length)" end
  ' "$renovate")"
  check "$file image read by the regex manager" "ghcr.io/dan-petty/devtools 1.11.3 71" \
    "$(sed -E 's/ [0-9.]+ / 1.11.3 /' <<<"$got")"
done
check "regex manager takes the file pattern" "true" "$(jq -r '[.customManagers[].managerFilePatterns[]] | any(test("workflows"))' "$renovate")"
check "fix(deps) rule covers the regex manager" "true" \
  "$(jq -r '[.packageRules[] | select(.commitMessagePrefix == "fix(deps):") | (.matchManagers // [])[]] | index("custom.regex") != null' "$renovate")"

if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
