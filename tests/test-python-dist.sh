#!/usr/bin/env bash
# The check of the reusable workflow .github/workflows/python-dist.yml (#171), with no runner and no
# network. The workflow builds the wheel and the sdist with uv, writes SHA256SUMS.txt, attests the
# files with actions/attest, uploads them to the release of the caller and publishes the release only
# when the input publish is true. The test checks the trigger, the inputs, the permissions, the image,
# the order of the steps, the gate of the publish step, the pins of the actions and that the workflow
# installs no tool, and it runs actionlint on the file. It needs yq and actionlint. Run it from the
# repository root: `tests/test-python-dist.sh`.
# The expressions of a workflow are text, so the single quotes of this file are right.
# shellcheck disable=SC2016
set -euo pipefail

workflow=".github/workflows/python-dist.yml"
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
check "job permissions" '{"contents":"write","id-token":"write","attestations":"write"}' \
  "$(yq -o=json -I=0 '.jobs[].permissions' "$workflow")"
check "job timeout" "true" "$(yq -r '.jobs[].["timeout-minutes"] > 0' "$workflow")"
check "job runner" "\${{ inputs.runs-on || 'ubuntu-26.04' }}" "$(yq -r '.jobs[].["runs-on"]' "$workflow")"

# The job runs in the devtools image of lint.yml, with the same tag and digest.
check "job image" "$(yq -r '.jobs[].container.image' .github/workflows/lint.yml)" \
  "$(yq -r '.jobs[].container.image' "$workflow")"

# The inputs.
check "input names" "publish,python-version,ref,runs-on,tag" \
  "$(yq -r '.on.workflow_call.inputs | keys | sort | join(",")' "$workflow")"
for name in ref tag; do
  check "input $name type" "string" "$(yq -r ".on.workflow_call.inputs.\"$name\".type" "$workflow")"
  check "input $name required" "true" "$(yq -r ".on.workflow_call.inputs.\"$name\".required" "$workflow")"
done
check "input python-version type" "string" "$(yq -r '.on.workflow_call.inputs."python-version".type' "$workflow")"
check "input python-version default" "3.14" "$(yq -r '.on.workflow_call.inputs."python-version".default' "$workflow")"
check "input publish type" "boolean" "$(yq -r '.on.workflow_call.inputs.publish.type' "$workflow")"
check "input publish default" "false" "$(yq -r '.on.workflow_call.inputs.publish.default' "$workflow")"
check "input runs-on type" "string" "$(yq -r '.on.workflow_call.inputs."runs-on".type' "$workflow")"
check "input runs-on default" "" "$(yq -r '.on.workflow_call.inputs."runs-on".default' "$workflow")"
for name in python-version publish runs-on; do
  check "input $name required" "false" "$(yq -r ".on.workflow_call.inputs.\"$name\".required // false" "$workflow")"
done

# The steps run in this order.
check "step order" "checkout,build,checksums,attest,upload" \
  "$(yq -r '[.jobs[].steps[] | .id // ""] | join(",")' "$workflow")"
step() { # ID EXPRESSION
  yq -r ".jobs[].steps[] | select(.id == \"$1\") | $2" "$workflow"
}

# Each action is pinned to a commit SHA with its release tag in a comment, and Renovate updates both.
uses="$(grep -E '^ +uses: ' "$workflow" | sed -E 's/^ +uses: //')"
check "actions" "actions/attest,actions/checkout" "$(sed -E 's/@.*//' <<<"$uses" | sort | paste -sd, -)"
while IFS= read -r line; do
  if [[ "$line" =~ ^actions/[a-z-]+@[0-9a-f]{40}\ #\ v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    check "pin ${line%%@*}" "pinned" "pinned"
  else
    check "pin ${line%%@*}" "pinned" "$line"
  fi
done <<<"$uses"

check "checkout ref" '${{ inputs.ref }}' "$(step checkout '.with.ref')"
check "checkout credentials" "false" "$(step checkout '.with."persist-credentials"')"

# uv uses the Python of the image and downloads none.
check "build env python" '${{ inputs.python-version }}' "$(step build '.env.PYTHON_VERSION')"
check "build env downloads" "never" "$(step build '.env.UV_PYTHON_DOWNLOADS')"
check "build command" 'uv build --python "$PYTHON_VERSION"' "$(step build '.run')"

check "checksums file" "true" "$(step checksums '.run | test("sha256sum .*SHA256SUMS.txt")')"
check "checksums dir" "true" "$(step checksums '.run | test("dist")')"

# No predicate input: the action then writes the SLSA build provenance.
check "attest inputs" "subject-path" "$(step attest '.with | keys | join(",")')"
check "attest subjects" "dist/*.whl dist/*.tar.gz" "$(step attest '.with."subject-path"' | xargs)"

check "upload env tag" '${{ inputs.tag }}' "$(step upload '.env.TAG')"
check "upload env publish" '${{ inputs.publish }}' "$(step upload '.env.PUBLISH')"
check "upload env token" '${{ github.token }}' "$(step upload '.env.GH_TOKEN')"
check "upload command" "true" "$(step upload '.run | test("gh release upload --clobber --repo \"\\$GITHUB_REPOSITORY\" \"\\$TAG\"")')"
check "upload files" "true" \
  "$(step upload '.run | (test("dist/\\*\\.whl") and test("dist/\\*\\.tar\\.gz") and test("dist/SHA256SUMS\\.txt"))')"
# The release is published after the upload passes, and only when publish is true.
check "publish command" "true" \
  "$(step upload '.run | test("gh release edit --repo \"\\$GITHUB_REPOSITORY\" \"\\$TAG\" --draft=false")')"
check "publish gate" "true" "$(step upload '.run | test("if \\[ \"\\$PUBLISH\" = \"true\" \\]")')"
upload_run="$(step upload '.run')"
check "publish after upload" "gh release upload,gh release edit" \
  "$(grep -o 'gh release [a-z]*' <<<"$upload_run" | paste -sd, -)"
check "one gh release edit" "1" "$(grep -c 'gh release edit' "$workflow")"
# An input goes to a step only through env, so the run lines hold no expression.
check "run lines with an expression" "0" "$(yq -r '[.jobs[].steps[].run // "" | select(test("\\$\\{\\{"))] | length' "$workflow")"

# The tools come from the image: the workflow installs none.
if grep -nE 'setup-(uv|python)|pip install|apt-get|uv-version' "$workflow"; then
  check "install steps" "none" "found"
else
  check "install steps" "none" "none"
fi

actionlint_status=0
actionlint "$workflow" >/dev/null || actionlint_status=$?
check "actionlint exit" "0" "$actionlint_status"

[ "$failures" -eq 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "all checks passed"
