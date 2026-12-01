#!/usr/bin/env bash
# The check of the output of changes.yml on the fixture filters of the job changes-fixture of ci.yml.
# The job gives the event name and the output `changes` of two calls, and this script compares them
# with the result that each event must give. Run it as
# `tests/test-changes-output.sh EVENT DEFAULT ALL`:
#   EVENT    the event of the run (github.event_name).
#   DEFAULT  the output of the call with the defaults and the quantifier every. Its filter
#            `everything` matches each file, and its filter `nothing` needs a file that matches the
#            two patterns, so no file matches it.
#   ALL      the output of the call with all-when-not-pull-request true and the same filters.
# A pull request and a push compare files, so `everything` is true and `nothing` is false. For each
# other event the call has no base: each filter is true. With all-when-not-pull-request, a push has
# no comparison either.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "usage: $0 EVENT DEFAULT ALL" >&2
  exit 2
fi
event="$1" default="$2" all="$3"

failures=0

# expect NAME OUTPUT EVERYTHING NOTHING: OUTPUT must be exactly the two filters with these values.
expect() {
  local name="$1" output="$2" everything="$3" nothing="$4"
  if jq -e --argjson e "$everything" --argjson n "$nothing" \
    'type == "object" and . == {everything: $e, nothing: $n}' <<<"$output" >/dev/null 2>&1; then
    echo "ok   $name: $output"
  else
    echo "FAIL $name: got $output, want everything=$everything nothing=$nothing"
    failures=$((failures + 1))
  fi
}

case "$event" in
  pull_request)
    expect default "$default" true false
    expect all "$all" true false
    ;;
  push)
    expect default "$default" true false
    expect all "$all" true true
    ;;
  *)
    expect default "$default" true true
    expect all "$all" true true
    ;;
esac

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed" >&2
  exit 1
fi
