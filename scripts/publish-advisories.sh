#!/usr/bin/env bash
# Selects the draft repository advisories that a release makes due, and publishes them. The reusable
# workflow .github/workflows/advisories.yml runs it after a release. A local run gives the same result:
#
#   scripts/publish-advisories.sh v1.4.0 drafts.json tags.txt
#
# Usage: scripts/publish-advisories.sh [--apply] <tag> <drafts> <tags>
#
# <tag> is the tag of the release, such as v1.4.0. <drafts> is the JSON of
# `gh api --paginate "repos/$REPO/security-advisories?state=draft&per_page=100"`: one array, or one
# array for each page. <tags> holds the tags of the repository, one on each line.
#
# A draft is due when each vulnerability of it names in `patched_versions` one version (an optional
# leading "v" is removed) at or below the released version (`sort -V`). An empty value, a range and a
# list are not due. A due draft with no severity, no description or no package is skipped.
#
# Without --apply the script makes no request. It prints one line for each draft:
#   due <ghsa-id> <body of the PATCH request>   the draft is due
#   skipped <reason>                            the draft is not due; the line holds no id
# The reasons are later-version, not-a-version, and missing-severity, missing-description and
# missing-package (joined with "+" when a draft lacks more than one field).
#
# With --apply the script sends one PATCH with state=published for each due draft, with `gh api` and
# the token of the environment (GH_TOKEN), for the repository of the variable REPOSITORY. When a
# request fails, such as with HTTP 422, the script prints the message of GitHub, goes on with the next
# draft and exits 1 at the end. It appends a summary to the file of GITHUB_STEP_SUMMARY: the ids of the
# published drafts, and the count and the reason codes of the other drafts, never their ids or text,
# because the log of a run of a public repository is public.
#
# When a due version has no release tag (release-please raised the version), the body of the request
# also sets patched_versions to the released version.
set -euo pipefail

apply=false
if [ "${1-}" = "--apply" ]; then
  apply=true
  shift
fi
tag="${1:?usage: scripts/publish-advisories.sh [--apply] <tag> <drafts> <tags>}"
drafts="${2:?usage: scripts/publish-advisories.sh [--apply] <tag> <drafts> <tags>}"
tags="${3:?usage: scripts/publish-advisories.sh [--apply] <tag> <drafts> <tags>}"
released="${tag#v}"
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"

# version_le A B: A is at or below B.
version_le() {
  [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | sed -n 1p)" = "$1" ]
}

# The body of the request of a due draft: the state, and the vulnerabilities with the released version
# in each patched_versions that no tag names.
# shellcheck disable=SC2016 # The variables of jq, not of the shell.
body_jq='
  ($tags | split("\n") | map(ltrimstr("v"))) as $known
  | (.vulnerabilities // []) as $v
  | ($v | map(.patched_versions | gsub("^\\s+|\\s+$"; "") | ltrimstr("v"))) as $patched
  | ($patched | map(. as $p | ($known | any(. == $p)) | not)) as $untagged
  | if any($untagged[]; .) then
      {state: "published", vulnerabilities: [range(0; $v | length) as $i | $v[$i]
        | {package: {ecosystem: .package.ecosystem, name: .package.name},
           vulnerable_version_range, vulnerable_functions,
           patched_versions: (if $untagged[$i] then $released else $patched[$i] end)}
        | with_entries(select(.value != null))]}
    else {state: "published"} end'

mapfile -t items < <(jq -c -s 'add // [] | .[]' "$drafts")

due_ids=()
due_bodies=()
reasons=()
for item in "${items[@]}"; do
  mapfile -t patched < <(jq -r '(.vulnerabilities // [])[] | (.patched_versions // "") | gsub("^\\s+|\\s+$"; "")' <<<"$item")
  # A value that is not one version outranks a later version.
  reason=""
  if [ "${#patched[@]}" -eq 0 ]; then
    reason="not-a-version"
  fi
  for version in "${patched[@]}"; do
    if [[ ! "$version" =~ ^[0-9A-Za-z][0-9A-Za-z._+-]*$ ]]; then
      reason="not-a-version"
    elif [ -z "$reason" ] && ! version_le "${version#v}" "$released"; then
      reason="later-version"
    fi
  done
  if [ "$reason" = "later-version" ]; then
    for version in "${patched[@]}"; do
      [[ "$version" =~ ^[0-9A-Za-z][0-9A-Za-z._+-]*$ ]] || reason="not-a-version"
    done
  fi
  if [ -z "$reason" ]; then
    missing=$(jq -r '[
        (if ((.severity // "") == "") then "missing-severity" else empty end),
        (if (((.description // "") | gsub("\\s"; "")) == "") then "missing-description" else empty end),
        (if any(.vulnerabilities[]; ((.package.name // "") == "") or ((.package.ecosystem // "") == ""))
          then "missing-package" else empty end)
      ] | join("+")' <<<"$item")
    reason="$missing"
  fi
  if [ -n "$reason" ]; then
    echo "skipped $reason"
    reasons+=("$reason")
    continue
  fi
  ghsa=$(jq -r '.ghsa_id' <<<"$item")
  body=$(jq -c --rawfile tags "$tags" --arg released "$released" "$body_jq" <<<"$item")
  echo "due $ghsa $body"
  due_ids+=("$ghsa")
  due_bodies+=("$body")
done

if [ "$apply" != true ]; then
  exit 0
fi

: "${REPOSITORY:?the variable REPOSITORY (owner/name) is not set}"
published=()
for i in "${!due_ids[@]}"; do
  if response=$(gh api --method PATCH "repos/$REPOSITORY/security-advisories/${due_ids[$i]}" --input - <<<"${due_bodies[$i]}" 2>&1); then
    published+=("${due_ids[$i]}")
    continue
  fi
  message=$(printf '%s' "$response" | tr '\n' ' ' | head -c 1000)
  echo "::error title=Advisory not published::$message"
  case "$response" in
    *"HTTP 422"*) reasons+=("publish-refused") ;;
    *) reasons+=("publish-failed") ;;
  esac
done

plural() { [ "$1" -eq 1 ] && echo draft || echo drafts; }
{
  echo "## Repository advisories"
  echo
  if [ "${#published[@]}" -gt 0 ]; then
    echo "Published ${#published[@]} $(plural "${#published[@]}"):"
    echo
    printf -- '- %s\n' "${published[@]}"
  else
    echo "Published 0 drafts."
  fi
  if [ "${#reasons[@]}" -gt 0 ]; then
    echo
    echo "Not published: ${#reasons[@]} $(plural "${#reasons[@]}")."
    echo
    echo "| Reason | Count |"
    echo "| --- | --- |"
    printf '%s\n' "${reasons[@]}" | LC_ALL=C sort | uniq -c | while read -r count reason; do
      echo "| $reason | $count |"
    done
  fi
} >>"$summary"

# A draft that GitHub refused fails the run, after the other drafts got their request.
[ "${#published[@]}" -eq "${#due_ids[@]}" ]
