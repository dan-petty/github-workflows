#!/usr/bin/env bash
# The check of scripts/publish-advisories.sh, with no runner and no network. The script reads saved lists
# of draft advisories (tests/fixtures/advisories/) and the tags of the repository. The selection run
# makes no request. The apply run calls `gh`, so the test puts a stub `gh` on PATH that logs each call
# and answers as the case says. It needs jq. Run it from the repository root:
# `tests/test-publish-advisories.sh`.
set -euo pipefail

script="scripts/publish-advisories.sh"
fixtures="tests/fixtures/advisories"

stub=$(mktemp -d)
trap 'rm -rf "$stub"' EXIT
log="$stub/calls.log"
summary="$stub/summary.md"

# The stub of gh: it appends each call and its body to the log. A call for a ghsa id that has a file
# $GH_STUB_FAIL/<id> prints the content of the file to stderr and exits 1, as gh does for an HTTP error.
cat >"$stub/gh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >>"$GH_STUB_LOG"
body=$(cat)
printf '%s\n' "$body" >>"$GH_STUB_LOG"
id=""
for word in "$@"; do
  case "$word" in repos/*) id="${word##*/}" ;; esac
done
if [ -f "$GH_STUB_FAIL/$id" ]; then
  cat "$GH_STUB_FAIL/$id" >&2
  exit 1
fi
echo '{}'
EOF
chmod +x "$stub/gh"
mkdir "$stub/fail"

failures=0
check() { # NAME WANT GOT
  if [ "$2" = "$3" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1"
    printf '     want: %s\n     got:  %s\n' "$2" "$3"
    failures=$((failures + 1))
  fi
}

# The selection run sends no request: the test puts the stub gh on PATH, and checks at the end that the
# log of its calls is empty.
: >"$log"
select_run() { # TAG DRAFTS
  PATH="$stub:$PATH" GH_STUB_LOG="$log" GH_STUB_FAIL="$stub/fail" \
    "$script" "$1" "$fixtures/$2" "$fixtures/tags.txt" 2>&1 || true
}

# The apply run writes its output to $output and its exit status to $status.
apply_run() { # TAG DRAFTS
  : >"$log"
  : >"$summary"
  status=0
  output=$(PATH="$stub:$PATH" GH_STUB_LOG="$log" GH_STUB_FAIL="$stub/fail" GITHUB_STEP_SUMMARY="$summary" \
    REPOSITORY=owner/example "$script" --apply "$1" "$fixtures/$2" "$fixtures/tags.txt" 2>&1) || status=$?
}

# A draft that the tag names is due: the script prints its id and the body of the request, and sends none.
check "due: the draft is selected" \
  'due GHSA-aaaa-aaaa-aaa1 {"state":"published"}' \
  "$(select_run v1.4.0 due.json)"

# A due version that has no release tag: the body sets patched_versions to the released version.
check "due with no release tag: patched_versions is the released version" \
  'due GHSA-aaaa-aaaa-aaa2 {"state":"published","vulnerabilities":[{"package":{"ecosystem":"pip","name":"example-package"},"vulnerable_version_range":"< 1.3.9","patched_versions":"1.4.0"}]}' \
  "$(select_run v1.4.0 untagged.json)"

# A version below the release, with a leading v and a tag: due, and the body keeps the value.
check "leading v: the draft is due, with no rewrite" \
  'due GHSA-aaaa-aaaa-aaa9 {"state":"published"}' \
  "$(select_run v1.4.0 leading-v.json)"

# A later version is counted and not named.
check "later version: counted with its reason code, no id" \
  'skipped later-version' \
  "$(select_run v1.4.0 later.json)"

# An empty value, a range and a list are not one version.
check "empty, range and list: not a version, no id" \
  'skipped not-a-version
skipped not-a-version
skipped not-a-version' \
  "$(select_run v1.4.0 not-a-version.json)"

# A due draft with a missing field is skipped, with the name of the field.
check "missing severity" 'skipped missing-severity' "$(select_run v1.4.0 missing-severity.json)"
check "missing description" 'skipped missing-description' "$(select_run v1.4.0 missing-description.json)"
check "missing package" 'skipped missing-package' "$(select_run v1.4.0 missing-package.json)"

# An empty list of drafts is no error, and the tag may have no v.
check "no draft: no output" "" "$(select_run 1.4.0 empty-list.json)"

check "the selection run sends no request" "" "$(cat "$log")"

# The apply run: one draft is due, and the step summary names it and counts the other two drafts.
apply_run v1.4.0 mixed.json
check "apply: the exit status" "0" "$status"
check "apply: one request, with the body" \
  'api --method PATCH repos/owner/example/security-advisories/GHSA-aaaa-aaaa-aaa1 --input -
{"state":"published"}' \
  "$(cat "$log")"
check "apply: the summary names only the published draft" \
  '## Repository advisories

Published 1 draft:

- GHSA-aaaa-aaaa-aaa1

Not published: 2 drafts.

| Reason | Count |
| --- | --- |
| later-version | 1 |
| not-a-version | 1 |' \
  "$(cat "$summary")"
check "apply: the summary and the output name no other id" "0" \
  "$({ cat "$summary"; echo "$output"; } | grep -c -E 'GHSA-aaaa-aaaa-aaa[2-9]' || true)"

# HTTP 422 on the first draft: the script keeps the message, patches the second draft, and exits 1.
printf '%s\n' 'Validation Failed: the draft has a temporary private fork with an open pull request (HTTP 422)' \
  >"$stub/fail/GHSA-aaaa-aaaa-aaa1"
apply_run v1.4.0 two-due.json
check "422: the exit status" "1" "$status"
check "422: both drafts get a request" \
  'api --method PATCH repos/owner/example/security-advisories/GHSA-aaaa-aaaa-aaa1 --input -
{"state":"published"}
api --method PATCH repos/owner/example/security-advisories/GHSA-aaaa-aaaa-aaa2 --input -
{"state":"published","vulnerabilities":[{"package":{"ecosystem":"pip","name":"example-package"},"vulnerable_version_range":"< 1.3.9","patched_versions":"1.4.0"}]}' \
  "$(cat "$log")"
check "422: the message of GitHub stays in the output" "1" \
  "$(grep -c 'Validation Failed: the draft has a temporary private fork' <<<"$output" || true)"
check "422: the output does not name the refused draft" "0" \
  "$(grep -c 'GHSA-aaaa-aaaa-aaa1' <<<"$output" || true)"
check "422: the summary names the published draft and the reason code" \
  '## Repository advisories

Published 1 draft:

- GHSA-aaaa-aaaa-aaa2

Not published: 1 draft.

| Reason | Count |
| --- | --- |
| publish-refused | 1 |' \
  "$(cat "$summary")"
rm -f "$stub/fail/GHSA-aaaa-aaaa-aaa1"

# No due draft: no request, no failure.
apply_run v1.4.0 later.json
check "no due draft: the exit status" "0" "$status"
check "no due draft: no request" "" "$(cat "$log")"

if [ "$failures" -ne 0 ]; then
  echo "$failures check(s) failed" >&2
  exit 1
fi
