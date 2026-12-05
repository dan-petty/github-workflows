#!/usr/bin/env bash
# The check of the step `Enable auto-merge on the release pull request` of
# .github/workflows/release.yml, with no runner and no network: a stub `gh` on PATH logs each call, and
# gives the labels and the auto-merge state of each pull request of the case. The test reads the script
# from the workflow, so it runs the text that a caller gets. It needs yq and jq. Run it from the
# repository root: `tests/test-release-hold.sh`.
set -euo pipefail

workflow=".github/workflows/release.yml"
step_script=$(yq -r '.jobs.release-please.steps[] |
  select(.name == "Enable auto-merge on the release pull request") | .run' "$workflow")
if [ -z "$step_script" ]; then
  echo "FAIL the workflow holds no step Enable auto-merge on the release pull request" >&2
  exit 1
fi

stub=$(mktemp -d)
trap 'rm -rf "$stub"' EXIT
log="$stub/calls.log"
mkdir "$stub/json"

cat >"$stub/gh" <<'EOF'
#!/usr/bin/env bash
# The stub of gh: it appends each call to the log, and prints the JSON of the pull request of a
# `pr view` call. A `pr merge` call writes nothing.
set -euo pipefail
printf '%s\n' "$*" >>"$GH_STUB_LOG"
if [ "$1" = pr ] && [ "$2" = view ]; then
  cat "$GH_STUB_JSON/$3.json"
fi
EOF
chmod +x "$stub/gh"

reset() {
  : >"$log"
  rm -f "$stub"/json/*.json
}

pull_request() { # NUMBER JSON
  printf '%s\n' "$2" >"$stub/json/$1.json"
}

run_step() { # RELEASE_PR RELEASE_PRS
  local status=0
  env PATH="$stub:$PATH" GH_STUB_LOG="$log" GH_STUB_JSON="$stub/json" \
    REPOSITORY=owner/example GH_TOKEN=x RELEASE_PR="$1" RELEASE_PRS="$2" \
    bash -e -c "$step_script" >/dev/null 2>&1 || status=$?
  cat "$log"
  if [ "$status" -ne 0 ]; then
    echo "exit $status"
  fi
}

failures=0
check() { # NAME WANT GOT
  if [ "$2" = "$3" ]; then
    echo "ok   $1: $3"
  else
    echo "FAIL $1: got '$3', want '$2'"
    failures=$((failures + 1))
  fi
}

held_on='{"labels":[{"name":"hold-release"}],"autoMergeRequest":{"enabledBy":{"login":"dan-petty"}}}'
held_off='{"labels":[{"name":"hold-release"}],"autoMergeRequest":null}'
unheld='{"labels":[{"name":"dependencies"}],"autoMergeRequest":null}'

# A held pull request with auto-merge on: the step turns auto-merge off, and runs no --auto.
reset
pull_request 7 "$held_on"
check "held: auto-merge on turns auto-merge off" \
  "pr view 7 --repo owner/example --json labels,autoMergeRequest
pr merge 7 --repo owner/example --disable-auto" \
  "$(run_step '' '[{"number":7}]')"

# A held pull request with auto-merge off: the step runs no merge call.
reset
pull_request 7 "$held_off"
check "held: auto-merge off stays off" \
  "pr view 7 --repo owner/example --json labels,autoMergeRequest" \
  "$(run_step '' '[{"number":7}]')"

# The single pull request output of release-please, with no label: the step keeps auto-merge on.
reset
pull_request 8 "$unheld"
check "unheld: the single pull request gets auto-merge" \
  "pr view 8 --repo owner/example --json labels,autoMergeRequest
pr merge 8 --repo owner/example --auto --squash" \
  "$(run_step '{"number":8}' '')"

# A held and an unheld pull request of one run: each gets its call, after its own read.
reset
pull_request 7 "$held_on"
pull_request 8 "$unheld"
check "mixed: each pull request gets its call" \
  "pr view 7 --repo owner/example --json labels,autoMergeRequest
pr merge 7 --repo owner/example --disable-auto
pr view 8 --repo owner/example --json labels,autoMergeRequest
pr merge 8 --repo owner/example --auto --squash" \
  "$(run_step '' '[{"number":7},{"number":8}]')"

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed" >&2
  exit 1
fi
