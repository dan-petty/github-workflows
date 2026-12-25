#!/usr/bin/env bash
# The check of the input `container` of ansible.yml, generated-files.yml, k8s-validate.yml,
# opentofu.yml, pr-title.yml, pre-commit.yml and private-data.yml in .github/workflows/ (#206, #279,
# #337), with no runner and no network. A caller whose runner is already the devtools image passes `container: false`, so the job
# runs on that runner and not in a second container. The default is `true`, so a caller that passes
# no input gets the container as before. The test needs yq. Run it from the repository root:
# `tests/test-container-input.sh`. It also needs jq.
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
check_image_pattern="^\\$\\{\\{ contains\\(inputs\\.check-image, '@sha256:'\\) && inputs\\.check-image \\|\\| $expression \\}\\}$"

for file in ansible generated-files k8s-validate opentofu pr-title pre-commit private-data; do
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

# The image that the job starts for a value of check-image. node evaluates the expression of the
# workflow: its operators && and || give an operand, as the ones of GitHub do. A value with no digest
# gives the devtools image or no container, never the image of the caller.
image_expression="$(yq -r '.jobs.repository-checks.container.image' "$workflow" |
  sed -E 's/^\$\{\{ (.*) \}\}$/\1/; s/inputs\.([a-z-]+)/inputs["\1"]/g')"
selected() { # CHECK_IMAGE CONTAINER
  node -e '
    const [expression, image, container] = process.argv.slice(1);
    const inputs = { "check-image": image, container: container === "true" };
    const contains = (text, part) => text.toLowerCase().includes(part.toLowerCase());
    console.log(new Function("inputs", "contains", "return " + expression)(inputs, contains));
  ' "$image_expression" "$1" "$2" | sed -E 's/^(ghcr\.io\/dan-petty\/devtools):.*/\1/'
}
digest="$(printf '%064d' 0)"
pinned="example.com/tools:1.0@sha256:$digest"
check "check-image with a digest starts" "$pinned" "$(selected "$pinned" true)"
check "check-image with a digest starts, with container false" "$pinned" "$(selected "$pinned" false)"
check "check-image with a tag only starts" "ghcr.io/dan-petty/devtools" "$(selected example.com/tools:1.0 true)"
check "check-image with a tag only starts, with container false" "" "$(selected example.com/tools:1.0 false)"
check "an empty check-image starts" "ghcr.io/dan-petty/devtools" "$(selected "" true)"
check "an empty check-image starts, with container false" "" "$(selected "" false)"

# The first step refuses a value with no digest, so the job fails. The job runs it with sh.
check "k8s-validate job repository-checks first step" "true" \
  "$(yq -r '.jobs.repository-checks.steps[0].env | has("CHECK_IMAGE")' "$workflow")"
check "k8s-validate job repository-checks first step condition" "\${{ inputs.check-image != '' }}" \
  "$(yq -r '.jobs.repository-checks.steps[0].if' "$workflow")"
digest_step="$(yq -r '.jobs.repository-checks.steps[0].run' "$workflow")"
for case in "0 $pinned" "1 example.com/tools:1.0" "1 example.com/tools:1.0@sha256:12"; do
  got=0
  CHECK_IMAGE="${case#* }" sh -ec "$digest_step" >/dev/null || got=$?
  check "k8s-validate check-image ${case#* } exit" "${case%% *}" "$got"
done

# Renovate reads the image of each expression through the regex manager of .github/renovate.json, and
# the rule fix(deps) covers that manager, so a new image makes a release for the callers.
renovate=".github/renovate.json"
for file in ansible generated-files k8s-validate opentofu pr-title pre-commit private-data; do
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
