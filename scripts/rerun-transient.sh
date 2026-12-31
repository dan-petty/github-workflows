#!/usr/bin/env bash
# Runs the failed jobs of a workflow run again, one time, when the log of each failed job shows a
# temporary cause: the network, a registry, a runner or a time limit. The reusable workflow
# .github/workflows/rerun-transient.yml runs it. A local run without --apply, or with --dry-run, changes
# nothing:
#
#   REPOSITORY=owner/example scripts/rerun-transient.sh 123456789
#
# Usage: scripts/rerun-transient.sh [--apply | --dry-run] <run-id>
#        scripts/rerun-transient.sh --classify <file>
#
# The script leaves a run as it is when one of these is true:
#   - It is not the first attempt. So a run gets at most one new attempt, and no state is stored.
#   - It is no run of a pull request and no run of a push to the default branch.
#   - The pull request is closed, has a newer commit or comes from a fork.
#   - The default branch has a newer commit than the push.
#   - One failed job shows a fault of the change, or no known cause. A new attempt cannot fix that job.
#   - GitHub started no job, such as for a spending limit. A new attempt ends in the same way.
#
# The names of the jobs that only join other jobs, such as "CI gate", come from GATE_JOBS, one on each
# line. Their log holds no cause, so the script does not judge them.
#
# With --apply the script asks GitHub to run the failed jobs again and writes one comment on the pull
# request. The comment names each job and its cause in fixed words. It holds no text of a log, because
# the code of the pull request writes the log. For the same reason the script only searches the log. A
# push has no pull request, so only the summary of the job names its jobs and their causes.
#
# --classify prints the cause of one log file and makes no request. The first word is the verdict:
# `temporary`, `change`, `account` or `unknown`.
set -euo pipefail

# The lines before an error that belong to it. A log holds the output of each step, and a step that
# passed can print the text of a network error, such as a test of a retry.
window=80

usage="usage: scripts/rerun-transient.sh [--apply | --dry-run] <run-id> | --classify <file>"

# A fault of the change. One line of this kind wins over each temporary cause: a test can print the
# text of a network error. pytest, unittest, Go, conftest and TAP write these lines.
change_pattern='^(FAILED|ERROR) [^ ]*tests?/|^FAILED \((failures|errors)=|^--- FAIL: |^FAIL - |^not ok [0-9]'

# GitHub started no job for a reason of the account.
account_pattern='account payments have failed|spending limit needs to be increased|account is locked due to a billing issue'

# One temporary cause on each line: the words for the comment, a tab, and the extended regular
# expression. The first cause that matches gives the words.
temporary_causes() {
  cat <<'CAUSES'
the runner stopped	lost communication with the server|runner has received a shutdown signal|No space left on device
a schema download failed	failed downloading schema
Ansible Galaxy did not answer	galaxy\.ansible\.com.*(HTTP Code: |HTTP Error )(429|5[0-9][0-9])|collection tar.*HTTP Error (429|5[0-9][0-9])
a container registry did not answer	toomanyrequests|failed to (copy|authorize|resolve reference|do request|fetch oauth token)|error from registry|Docker login for .* failed|BLOB_UNKNOWN: blob unknown to registry
a Git download failed	RPC failed|early EOF|fetch-pack: |unable to access 'https://|hit [0-9]+s timeout running '[^']*git
a time limit ended it	^##\[error\].*timed out after [0-9.]+ minutes|exceeded the maximum execution time
a package download failed	(npm error|npm ERR!).*(ECONNRESET|ETIMEDOUT|EAI_AGAIN|E?50[0-9])|E: Failed to fetch|Failed to (fetch|download)[: ].*(https?://|CodeQL bundle)
the network failed	Temporary failure in name resolution|Could not resolve host|Connection (reset by peer|timed out)|connection reset by peer|TLS handshake timeout|i/o timeout|Client\.Timeout exceeded|ECONNRESET|ETIMEDOUT|EAI_AGAIN|curl: \((6|7|28|35|52|56)\)
a server answered with an error	returned error: (429|5[0-9][0-9])|HTTP (Error |Code: )?(429|50[0234])|(429|50[0234]) (Too Many Requests|Bad Gateway|Service Unavailable|Gateway Time-?out)|^##\[error\](Server Error|.*other side closed)
CAUSES
}

# Print the verdict of the log on stdin: the lines of each error and the lines before it.
classify() {
  local lines words pattern
  lines=$(sed -E 's/^\xEF?\xBB?\xBF?[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:.]+Z //; s/\x1B\[[0-9;]*[A-Za-z]//g; s/\r$//' |
    awk -v window="$window" '
      { line[NR] = $0 }
      /^##\[error\]/ {
        first = NR - window
        if (first <= last) first = last + 1
        for (i = first < 1 ? 1 : first; i <= NR; i++) print line[i]
        last = NR
      }')
  if grep -qE -- "$change_pattern" <<<"$lines"; then
    echo "change"
    return
  fi
  if grep -qE -- "$account_pattern" <<<"$lines"; then
    echo "account"
    return
  fi
  while IFS=$'\t' read -r words pattern; do
    if grep -qE -- "$pattern" <<<"$lines"; then
      echo "temporary $words"
      return
    fi
  done < <(temporary_causes)
  echo "unknown"
}

apply=false
case "${1-}" in
  --classify)
    classify <"${2:?$usage}"
    exit
    ;;
  --apply)
    apply=true
    shift
    ;;
  --dry-run) shift ;;
esac
run_id="${1:?$usage}"
[[ "$run_id" =~ ^[0-9]+$ ]] || {
  echo "$usage" >&2
  exit 2
}
repository="${REPOSITORY:?REPOSITORY names no repository, such as owner/example}"
summary="${GITHUB_STEP_SUMMARY:-/dev/null}"

leave() {
  echo "Left as it is: $1"
  echo "Left as it is: $1" >>"$summary"
  exit 0
}

run=$(gh api "repos/$repository/actions/runs/$run_id")
field() { jq -r "$1" <<<"$run"; }

[ "$(field .run_attempt)" = 1 ] || leave "the run had its new attempt."
case "$(field .conclusion)" in
  failure | cancelled | timed_out) ;;
  *) leave "the run did not fail." ;;
esac
pull=""
branch=""
case "$(field .event)" in
  pull_request)
    [ "$(field .head_repository.full_name)" = "$repository" ] || leave "the pull request comes from a fork."
    pull=$(field '.pull_requests[0].number // empty')
    [ -n "$pull" ] || leave "the pull request is closed."
    ;;
  push)
    branch=$(gh api "repos/$repository" --jq .default_branch)
    [ "$(field .head_branch)" = "$branch" ] || leave "it is a push to another branch than the default branch."
    ;;
  *) leave "it is no run of a pull request or of a push." ;;
esac

# Leave a run that does not belong to the newest commit of its pull request or of the default branch.
check_newest() {
  local newest
  if [ -n "$pull" ]; then
    newest=$(gh api "repos/$repository/pulls/$pull" --jq '.state + " " + .head.sha')
    [ "$newest" = "open $(field .head_sha)" ] || leave "the pull request is closed or has a newer commit."
  else
    newest=$(gh api "repos/$repository/git/ref/heads/$branch" --jq .object.sha)
    [ "$newest" = "$(field .head_sha)" ] || leave "the default branch has a newer commit."
  fi
}
check_newest

# A job that was cancelled says nothing about the change, but a newer run cancels a job too. So it needs
# the evidence of a time limit, as each other job needs evidence.
jobs=$(gh api --paginate "repos/$repository/actions/runs/$run_id/jobs?filter=latest&per_page=100" \
  --jq '.jobs[] | select(.conclusion == "failure" or .conclusion == "cancelled" or .conclusion == "timed_out")
    | [.id, .name] | @tsv')

rows=()
registry=false
while IFS=$'\t' read -r id name; do
  [ -n "$id" ] || continue
  if [ -n "${GATE_JOBS-}" ] && grep -qxF -- "$name" <<<"$GATE_JOBS"; then
    continue
  fi
  # The pull request can name a job. In a code span with no backtick, no name is a link or a mention.
  shown=$(tr -d '`|\n' <<<"$name")
  # A job that never started, or whose runner went away, can have no log. Its annotation has the cause.
  # A log with colors needs --allow-escape-sequences, or gh refuses it. A failed request with HTTP 404
  # or HTTP 410 means no log or an expired log, so its annotation has the cause. Another message leaves
  # the run, with the name of the job and the message of gh in code spans.
  error=$(mktemp)
  if log=$(gh api --allow-escape-sequences "repos/$repository/actions/jobs/$id/logs" 2>"$error"); then
    rm -f "$error"
  else
    message=$(tr '\n' ' ' <"$error" | tr -d '`|' | sed 's/ *$//')
    rm -f "$error"
    case "$message" in
      *"HTTP 404"* | *"HTTP 410"*) log="" ;;
      *) leave "the log of job \`$shown\` could not be read: \`$message\`" ;;
    esac
  fi
  verdict=$({
    printf '%s\n' "$log"
    gh api "repos/$repository/check-runs/$id/annotations" --jq \
      '.[] | select(.annotation_level == "failure") | .message | gsub("\n"; " ") | "##[error]" + .' 2>/dev/null || true
  } | classify)
  echo "$name: $verdict"
  echo "- \`$shown\`: ${verdict#temporary }" >>"$summary"
  case "$verdict" in
    temporary\ *)
      rows+=("- \`$shown\`: ${verdict#temporary }.")
      if [ "$verdict" = "temporary a container registry did not answer" ]; then
        registry=true
      fi
      ;;
    account) leave "GitHub started no job, because of a limit or a payment of the account." ;;
    *) leave "one job failed with no temporary cause." ;;
  esac
done <<<"$jobs"

[ "${#rows[@]}" -gt 0 ] || leave "no failed job has a log to read."

if [ "$apply" = false ]; then
  echo "Would run the failed jobs again."
  exit 0
fi

# A registry outage lasts some minutes. A run gets one new attempt, so wait before it starts.
if [ "$registry" = true ]; then
  delay="${RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS:-300}"
  [[ "$delay" =~ ^[0-9]+$ ]] ||
    leave "RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS is not a whole number of seconds: $delay"
  echo "Waiting $delay seconds for the container registry."
  sleep "$delay"
  # The wait can last minutes, and another rerun can start the new attempt in that time. The branch can
  # also get a new commit, or the pull request can close. Read both again before the request.
  run=$(gh api "repos/$repository/actions/runs/$run_id")
  [ "$(field .run_attempt)" = 1 ] || leave "the run had its new attempt."
  check_newest
fi

gh api --method POST "repos/$repository/actions/runs/$run_id/rerun-failed-jobs" >/dev/null
echo "The failed jobs run again." | tee -a "$summary"
[ -n "$pull" ] || exit 0
{
  echo "The failed jobs of [this run]($(field .html_url)) run again, one time, because the cause looks temporary:"
  echo
  printf '%s\n' "${rows[@]}"
  echo
  echo "If a job fails again, it stays failed."
} | jq -Rs '{body: .}' |
  gh api --method POST "repos/$repository/issues/$pull/comments" --input - >/dev/null
