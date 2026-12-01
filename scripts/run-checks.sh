#!/usr/bin/env bash
# Runs the checks of a repository for the job "Repository checks" of the reusable workflow
# .github/workflows/k8s-validate.yml. A local run gives the same result:
#
#   scripts/run-checks.sh <folder> $'k8s-test\ntests/test-browser-base.sh 3'
#
# Usage: scripts/run-checks.sh <folder> <lines>
#
# <folder> is the folder in which each line runs, such as the root of the repository. <lines> holds
# one check on each line, and a blank line is skipped. A line is a name and, after a space, the
# minutes that the check may run (a positive number, 5 when the line gives none):
#   a name with no "/"   a make target: `make -- <name>` in <folder>.
#   a name with a "/"    the path of an executable file below <folder>: `./<name>` in <folder>.
# The script checks each line before the first check runs. Then it runs the checks in order, each
# one in a log group, and stops the process group of a check at its time limit. The first check that
# fails or runs too long stops the run: the script writes an error that names the check, adds a row
# to the step summary, and exits 1.
set -euo pipefail

default_minutes=5
max_minutes=120

die() {
  echo "::error title=Check refused::$1"
  exit 1
}

folder="${1:?usage: scripts/run-checks.sh <folder> <lines>}"
lines="${2-}"
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"

[ -d "$folder" ] || die "the folder $folder does not exist"
cd "$folder"

names=()
limits=()
while IFS= read -r line; do
  [ -n "${line//[[:space:]]/}" ] || continue
  read -r -a words <<<"$line"
  [ "${#words[@]}" -le 2 ] || die "the line \"$line\" has more than two words: a name and the minutes"
  name="${words[0]}"
  minutes="${words[1]:-$default_minutes}"
  [[ "$name" =~ ^[A-Za-z0-9_][A-Za-z0-9_./+-]*$ ]] || die "the name \"$name\" of the line \"$line\" is not a make target or a path below the folder"
  [[ "$minutes" =~ ^[0-9]+(\.[0-9]+)?$ ]] || die "the minutes of the line \"$line\" are not a positive number"
  awk -v m="$minutes" -v max="$max_minutes" 'BEGIN { exit !(m > 0 && m <= max) }' ||
    die "the minutes of the line \"$line\" are not above 0 and at most $max_minutes"
  if [[ "$name" == */* ]]; then
    case "/$name/" in
      */../* | */./* | *//*) die "the path $name leaves the folder or holds an empty or . part" ;;
    esac
    [ -f "$name" ] && [ -x "$name" ] || die "$name is not an executable file"
  fi
  names+=("$name")
  limits+=("$minutes")
done <<<"$lines"

[ "${#names[@]}" -gt 0 ] || die "no check was given"

{
  echo "| Check | Result | Seconds |"
  echo "| --- | --- | --- |"
} >>"$summary"

for i in "${!names[@]}"; do
  name="${names[$i]}"
  minutes="${limits[$i]}"
  if [[ "$name" == */* ]]; then
    command=("./$name")
    shown="$name"
  else
    command=(make -- "$name")
    shown="make $name"
  fi
  echo "::group::$shown"
  started=$SECONDS
  status=0
  timeout --kill-after=10s "${minutes}m" "${command[@]}" || status=$?
  seconds=$((SECONDS - started))
  echo "::endgroup::"
  if [ "$status" -eq 0 ]; then
    echo "| \`$shown\` | passed | $seconds |" >>"$summary"
    continue
  fi
  if [ "$status" -eq 124 ] || [ "$status" -eq 137 ]; then
    echo "| \`$shown\` | timed out after $minutes minutes | $seconds |" >>"$summary"
    echo "::error title=Check failed::$name timed out after $minutes minutes"
  else
    echo "| \`$shown\` | failed with exit status $status | $seconds |" >>"$summary"
    echo "::error title=Check failed::$name failed with exit status $status"
  fi
  exit 1
done
