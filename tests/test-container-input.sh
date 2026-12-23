#!/usr/bin/env bash
# The check of the input `container` of .github/workflows/ansible.yml and k8s-validate.yml (#206),
# with no runner and no network. A caller whose runner is already the devtools image passes
# `container: false`, so the job runs on that runner and not in a second container. The default is
# `true`, so a caller that passes no input gets the container as before. The test needs yq. Run it
# from the repository root: `tests/test-container-input.sh`. It also needs jq.
#
# The job Repository checks of k8s-validate.yml also takes the input `check-image` (#311): the image
# of the caller comes first, and the container runs as root, because the image of the caller can have
# another user than the owner of the workspace.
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
expression="inputs\\.container && 'ghcr\\.io/dan-petty/devtools:[0-9.]+@sha256:[0-9a-f]{64}' \\|\\| ''"
pattern="^\\$\\{\\{ $expression \\}\\}$"
check_image_pattern="^\\$\\{\\{ inputs\\.check-image \\|\\| $expression \\}\\}$"

for file in ansible k8s-validate pr-title pre-commit private-data; do
  workflow=".github/workflows/$file.yml"
  check "$file input type" "boolean" "$(yq -r '.on.workflow_call.inputs.container.type' "$workflow")"
  check "$file input default" "true" "$(yq -r '.on.workflow_call.inputs.container.default' "$workflow")"
  check "$file input required" "false" "$(yq -r '.on.workflow_call.inputs.container.required // false' "$workflow")"
  while IFS=$'\t' read -r job value; do
    want="$pattern"
    if [ "$file/$job" = k8s-validate/repository-checks ]; then want="$check_image_pattern"; fi
    if [[ "$value" =~ $want ]]; then
      check "$file job $job container" "expression" "expression"
    else
      check "$file job $job container" "expression" "$value"
    fi
  done < <(yq -r '.jobs | to_entries[] | select(.value.container != null) | [.key, (.value.container | select(tag == "!!str") // .image)] | @tsv' "$workflow")
  check "$file jobs with a container" "$(yq -r '.jobs | length' "$workflow")" \
    "$(yq -r '[.jobs[] | select(.container != null)] | length' "$workflow")"
done

workflow=.github/workflows/k8s-validate.yml
check "k8s-validate check-image type" "string" "$(yq -r '.on.workflow_call.inputs.check-image.type' "$workflow")"
check "k8s-validate check-image default" "" "$(yq -r '.on.workflow_call.inputs.check-image.default' "$workflow")"
check "k8s-validate job repository-checks container user" "--user root" \
  "$(yq -r '.jobs.repository-checks.container.options' "$workflow")"

# The step that refuses an image with no digest, which the job runs with sh.
digest_step="$(yq -r '.jobs.repository-checks.steps[] | select(.env | has("CHECK_IMAGE")) | .run' "$workflow")"
digest="$(printf '%064d' 0)"
for case in "0 example.com/tools:1.0@sha256:$digest" "1 example.com/tools:1.0" "1 example.com/tools:1.0@sha256:12"; do
  got=0
  CHECK_IMAGE="${case#* }" sh -ec "$digest_step" >/dev/null || got=$?
  check "k8s-validate check-image ${case#* } exit" "${case%% *}" "$got"
done

# Renovate reads the image of each expression through the regex manager of .github/renovate.json, and
# the rule fix(deps) covers that manager, so a new image makes a release for the callers.
renovate=".github/renovate.json"
for file in ansible k8s-validate pr-title pre-commit private-data; do
  while IFS= read -r line; do
    got="$(jq -r --arg line "$line" '
      [.customManagers[] | select(.customType == "regex") | .matchStrings[]] as $patterns
      | [$patterns[] as $pattern | ($line | capture($pattern)? // empty)]
      | if length == 1 then .[0] | [.depName, .currentValue, (.currentDigest | length | tostring)] | join(" ") else "matches: \(length)" end
    ' "$renovate")"
    check "$file image read by the regex manager" "ghcr.io/dan-petty/devtools 1.11.3 71" \
      "$(sed -E 's/ [0-9.]+ / 1.11.3 /' <<<"$got")"
  done < <(grep -F "ghcr.io/dan-petty/devtools:" ".github/workflows/$file.yml")
done
check "regex manager takes the file pattern" "true" "$(jq -r '[.customManagers[].managerFilePatterns[]] | any(test("workflows"))' "$renovate")"
check "fix(deps) rule covers the regex manager" "true" \
  "$(jq -r '[.packageRules[] | select(.commitMessagePrefix == "fix(deps):") | (.matchManagers // [])[]] | index("custom.regex") != null' "$renovate")"

if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed"
  exit 1
fi
echo "all checks passed"
