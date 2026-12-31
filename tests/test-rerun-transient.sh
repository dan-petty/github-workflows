#!/usr/bin/env bash
# The check of scripts/rerun-transient.sh, with no runner and no network. The first part gives log files to
# --classify. The second part puts a stub `gh` on PATH that answers from files and logs each request that
# writes, so each case shows whether the script starts the failed jobs again. It needs jq. Run it from
# the repository root: `tests/test-rerun-transient.sh`.
set -euo pipefail

script="scripts/rerun-transient.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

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

# A log as GitHub gives it: a time before each line.
log() { # LINE...
  printf '2026-01-02T03:04:05.1234567Z %s\n' "$@"
}
exit_one="##[error]Process completed with exit code 1."
verdict() { # LINE...
  log "$@" >"$work/log"
  "$script" --classify "$work/log"
}

check "a schema download" "temporary a schema download failed" \
  "$(verdict "a.yaml - Role a failed validation: failed downloading schema at https://example.com/a.json" "$exit_one")"
check "Ansible Galaxy" "temporary Ansible Galaxy did not answer" \
  "$(verdict "[ERROR]: Error when finding available api versions from default (https://galaxy.ansible.com) (HTTP Code: 503, Message: Service Unavailable)" "$exit_one")"
check "a registry" "temporary a container registry did not answer" \
  "$(verdict "failed to copy: read tcp 192.0.2.1:38364->192.0.2.2:443: read: connection reset by peer" "$exit_one")"
check "a missing registry blob" "temporary a container registry did not answer" \
  "$(verdict "BLOB_UNKNOWN: blob unknown to registry" "$exit_one")"
check "a Git fetch of kustomize" "temporary a Git download failed" \
  "$(verdict "Error: accumulating components: loader.New \"hit 27s timeout running '/usr/bin/git fetch --depth=1 https://example.com/a v1'\"" "$exit_one")"
check "a time limit" "temporary a time limit ended it" \
  "$(verdict "make k8s-rules" "##[error]k8s-rules timed out after 1 minutes")"
check "the runner went away" "temporary the runner stopped" \
  "$(verdict "##[error]The self-hosted runner lost communication with the server.")"
check "a spending limit" "account" \
  "$(verdict "##[error]The job was not started because recent account payments have failed or your spending limit needs to be increased.")"
check "a finding with no network text" "unknown" \
  "$(verdict "a.yaml:3:1: error: too many blank lines" "$exit_one")"
check "an empty log" "unknown" "$(verdict "")"

# A test can print the text of a network error, and it is still a fault of the change.
check "pytest wins over a network text" "change" \
  "$(verdict "E   HTTP 503 Service Unavailable" "FAILED tests/test_a.py::test_retry - AssertionError" "$exit_one")"
check "unittest wins over a network text" "change" \
  "$(verdict "[Errno 104] Connection reset by peer" "FAILED (failures=1, skipped=1)" "$exit_one")"
check "conftest with colors wins over a network text" "change" \
  "$(verdict "curl: (22) The requested URL returned error: 503" $'\e[31mFAIL\e[0m - Combined - a policy' "$exit_one")"

# Only the lines before an error count: a step that passed can print the text of a network error.
quiet=()
for ((i = 0; i < 100; i++)); do quiet+=("line $i"); done
check "a network text far before the error" "unknown" \
  "$(verdict "curl: (22) The requested URL returned error: 503" "${quiet[@]}" "$exit_one")"

# The stub of gh. A request that writes goes to the log of the calls with its body.
cat >"$work/gh" <<'EOS'
#!/usr/bin/env bash
set -euo pipefail
path="" jq="" write=false input=false allow=false
while [ "$#" -gt 0 ]; do
  case "$1" in
    --jq) jq="$2"; shift ;;
    --method) write=true; shift ;;
    --input) input=true; shift ;;
    --allow-escape-sequences) allow=true ;;
    repos/*) path="${1%%\?*}" ;;
  esac
  shift
done
if [ "$write" = true ]; then
  echo "write $path" >>"$GH_STUB/calls"
  if [ "$input" = true ]; then cat >>"$GH_STUB/body"; fi
  echo '{}'
  exit
fi
case "$path" in
  */logs)
    id=$(basename "${path%/logs}")
    if [ -f "$GH_STUB/$id.logerror" ]; then cat "$GH_STUB/$id.logerror" >&2; exit 1; fi
    file="$GH_STUB/$id.log"
    if [ ! -f "$file" ]; then echo "gh: HTTP 404" >&2; exit 1; fi
    if [ "$allow" = false ] && [[ "$(cat "$file")" == *$'\e'* ]]; then
      echo "the response contains terminal escape sequences; pass --allow-escape-sequences to output it anyway" >&2
      exit 1
    fi
    cat "$file"
    exit
    ;;
  */annotations) file="$GH_STUB/$(basename "${path%/annotations}").annotations"; [ -f "$file" ] || file="$GH_STUB/none" ;;
  */jobs) file="$GH_STUB/jobs" ;;
  */actions/runs/*)
    reads=0
    if [ -f "$GH_STUB/run-reads" ]; then reads=$(wc -l <"$GH_STUB/run-reads"); fi
    echo "$path" >>"$GH_STUB/run-reads"
    file="$GH_STUB/run"
    if [ "$reads" -ge 1 ] && [ -f "$GH_STUB/run.2" ]; then file="$GH_STUB/run.2"; fi
    ;;
  */pulls/*)
    reads=0
    if [ -f "$GH_STUB/pull-reads" ]; then reads=$(wc -l <"$GH_STUB/pull-reads"); fi
    echo "$path" >>"$GH_STUB/pull-reads"
    file="$GH_STUB/pull"
    if [ "$reads" -ge 1 ] && [ -f "$GH_STUB/pull.2" ]; then file="$GH_STUB/pull.2"; fi
    ;;
  repos/owner/example) file="$GH_STUB/repository" ;;
  */git/ref/heads/main)
    file="$GH_STUB/branch"
    # The second read, after the wait, gets its own answer when a case gives one.
    if [ -f "$GH_STUB/branch-read" ] && [ -f "$GH_STUB/branch.2" ]; then file="$GH_STUB/branch.2"; fi
    : >"$GH_STUB/branch-read"
    ;;
  *) echo "the stub has no answer for $path" >&2; exit 1 ;;
esac
if [ -n "$jq" ]; then jq -r "$jq" "$file"; else cat "$file"; fi
EOS
chmod +x "$work/gh"

cat >"$work/sleep" <<'EOS'
#!/usr/bin/env bash
echo "sleep $*" >>"$GH_STUB/calls"
EOS
chmod +x "$work/sleep"

network() { log "failed downloading schema at https://example.com/a.json" "$exit_one"; }
registry() { log "BLOB_UNKNOWN: blob unknown to registry" "$exit_one"; }
# The base of each case: the first attempt of a run of an open pull request, with one failed job and
# its gate, and a job that passed.
case_start() {
  rm -rf "$work/stub"
  mkdir "$work/stub"
  : >"$work/stub/calls"
  : >"$work/stub/body"
  echo '[]' >"$work/stub/none"
  echo '{"run_attempt":1,"conclusion":"failure","event":"pull_request","head_sha":"abc","html_url":"https://example.com/runs/1","head_repository":{"full_name":"owner/example"},"pull_requests":[{"number":7}]}' >"$work/stub/run"
  echo '{"state":"open","head":{"sha":"abc"}}' >"$work/stub/pull"
  echo '{"jobs":[{"id":11,"name":"Validate","conclusion":"failure"},{"id":12,"name":"CI gate","conclusion":"failure"},{"id":13,"name":"Lint","conclusion":"success"}]}' >"$work/stub/jobs"
  network >"$work/stub/11.log"
  log "k8s: failure" "$exit_one" >"$work/stub/12.log"
}
edit() { # FILE FILTER
  jq "$2" "$work/stub/$1" >"$work/edited"
  mv "$work/edited" "$work/stub/$1"
}
run_case() { # [MODE]
  PATH="$work:$PATH" GH_STUB="$work/stub" REPOSITORY=owner/example GATE_JOBS="CI gate" \
    GITHUB_STEP_SUMMARY="$work/stub/summary" "$script" "${1---apply}" 1 >"$work/stub/output" 2>&1 || echo "exit $?"
  tr '\n' ' ' <"$work/stub/calls"
}
output_has() { # TEXT
  if grep -qF -- "$1" "$work/stub/output"; then echo true; else echo false; fi
}
rerun="write repos/owner/example/actions/runs/1/rerun-failed-jobs write repos/owner/example/issues/7/comments "

case_start
check "a temporary cause: one new attempt and one comment" "$rerun" "$(run_case)"
check "a schema download waits no time" "false" \
  "$(if grep -q '^sleep ' "$work/stub/calls"; then echo true; else echo false; fi)"
check "the comment names the job and the cause, and holds no text of the log" "true false" \
  "$(jq -r '"\(.body | contains("- `Validate`: a schema download failed.")) \(.body | contains("example.com/a.json"))"' "$work/stub/body")"

case_start
check "--dry-run writes nothing" "" "$(run_case --dry-run)"

case_start
edit run '.run_attempt = 2'
check "a second attempt gets no third" "" "$(run_case)"

case_start
edit run '.conclusion = "success"'
check "a run that passed" "" "$(run_case)"

# A push to the default branch: the same run with no pull request.
push_start() {
  case_start
  edit run '.event = "push" | .head_branch = "main" | .pull_requests = []'
  echo '{"default_branch":"main"}' >"$work/stub/repository"
  echo '{"object":{"sha":"abc"}}' >"$work/stub/branch"
}
new_attempt="write repos/owner/example/actions/runs/1/rerun-failed-jobs "

push_start
check "a push to the default branch: one new attempt and no comment" "$new_attempt" "$(run_case)"
check "the summary names the job and the cause of a push" "true" \
  "$(if grep -qF -- "- \`Validate\`: a schema download failed" "$work/stub/summary"; then echo true; else echo false; fi)"

push_start
check "--dry-run of a push writes nothing" "" "$(run_case --dry-run)"

push_start
edit run '.head_branch = "topic"'
check "a push to another branch" "" "$(run_case)"

push_start
edit branch '.object.sha = "def"'
check "a push with a newer commit on the default branch" "" "$(run_case)"

push_start
edit run '.run_attempt = 2'
check "a second attempt of a push gets no third" "" "$(run_case)"

push_start
log "FAILED tests/test_a.py::test_a - AssertionError" "$exit_one" >"$work/stub/11.log"
check "a push with a fault of the change" "" "$(run_case)"

push_start
registry >"$work/stub/11.log"
check "a registry fault of a push waits before the new attempt" "sleep 300 $new_attempt" "$(run_case)"

push_start
registry >"$work/stub/11.log"
echo '{"object":{"sha":"def"}}' >"$work/stub/branch.2"
check "a newer commit on the default branch during the wait leaves the run" "sleep 300 " "$(run_case)"

case_start
edit run '.event = "schedule"'
check "a run of a schedule" "" "$(run_case)"

case_start
edit run '.head_repository.full_name = "other/example"'
check "a pull request of a fork" "" "$(run_case)"

case_start
edit run '.pull_requests = []'
check "no open pull request" "" "$(run_case)"

case_start
edit pull '.head.sha = "def"'
check "a newer commit" "" "$(run_case)"

case_start
edit pull '.state = "closed"'
check "a closed pull request" "" "$(run_case)"

case_start
edit jobs '.jobs[2].conclusion = "failure"'
log "FAILED tests/test_a.py::test_a - AssertionError" "$exit_one" >"$work/stub/13.log"
check "one job with a fault of the change" "" "$(run_case)"

case_start
log "a finding" "$exit_one" >"$work/stub/11.log"
check "one job with no known cause" "" "$(run_case)"

case_start
edit jobs '.jobs |= [.[1]]'
check "only the gate failed" "" "$(run_case)"

case_start
rm "$work/stub/11.log"
echo '[{"annotation_level":"failure","message":"The job was not started because recent account payments have failed"}]' >"$work/stub/11.annotations"
check "GitHub started no job" "" "$(run_case)"

case_start
rm "$work/stub/11.log"
edit jobs '.jobs[0].conclusion = "cancelled"'
check "a job that a newer run cancelled" "" "$(run_case)"
echo '[{"annotation_level":"failure","message":"The job has exceeded the maximum execution time of 6m0s"}]' >"$work/stub/11.annotations"
check "a job that its time limit cancelled" "$rerun" "$(run_case)"

case_start
edit jobs '.jobs[0].name = "a`b | @team"'
check "a job name cannot leave its code span" "true" \
  "$(run_case >/dev/null; jq -r '.body | contains("- `ab  @team`: a schema download failed.")' "$work/stub/body")"

# A log with the colors of a tool. The stub refuses it the way gh refuses it without the option.
case_start
log $'\e[31mfailed downloading schema\e[0m at https://example.com/a.json' "$exit_one" >"$work/stub/11.log"
check "a temporary cause in a log with colors" "$rerun" "$(run_case)"
check "the colored case waits no time" "false" \
  "$(if grep -q '^sleep ' "$work/stub/calls"; then echo true; else echo false; fi)"

# A log request that gh cannot read for another reason than an absent or an expired log.
case_start
echo 'gh: HTTP 500' >"$work/stub/11.logerror"
check "a log that gh cannot read leaves the run" "" "$(run_case)"
check "the output names the job and the reason of gh" "true true" \
  "$(output_has 'Validate') $(output_has 'gh: HTTP 500')"

case_start
edit jobs '.jobs[0].name = "a`b | @team"'
echo 'gh: HTTP 500' >"$work/stub/11.logerror"
run_case >/dev/null
check "a job name cannot leave its code span on a log error" "true false" \
  "$(grep -qF "the log of job \`ab  @team\` could not be read: \`gh: HTTP 500\`" "$work/stub/summary" && echo true || echo false) $(grep -qF 'a`b' "$work/stub/summary" && echo true || echo false)"

case_start
rm "$work/stub/11.log"
echo 'gh: HTTP 410' >"$work/stub/11.logerror"
echo '[{"annotation_level":"failure","message":"The self-hosted runner lost communication with the server."}]' >"$work/stub/11.annotations"
check "an expired log keeps its annotation" "$rerun" "$(run_case)"

case_start
registry >"$work/stub/11.log"
check "a registry fault waits 300 seconds before the new attempt" "sleep 300 $rerun" "$(run_case)"

case_start
registry >"$work/stub/11.log"
export RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=0
check "the registry wait can be set to 0 seconds" "sleep 0 $rerun" "$(run_case)"
unset RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS

case_start
registry >"$work/stub/11.log"
export RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS=5m
check "a wait that is not a number of seconds leaves the run" "" "$(run_case)"
check "the output names the wait variable and its value" "true true" \
  "$(output_has 'RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS') $(output_has '5m')"
unset RERUN_TRANSIENT_REGISTRY_WAIT_SECONDS

case_start
registry >"$work/stub/11.log"
echo '{"state":"open","head":{"sha":"def"}}' >"$work/stub/pull.2"
check "a newer commit during the wait leaves the run" "sleep 300 " "$(run_case)"
check "the script reads the pull request again after the wait" "2" "$(wc -l <"$work/stub/pull-reads" | tr -d ' ')"

case_start
registry >"$work/stub/11.log"
edit run '.run_attempt = 2'
cp "$work/stub/run" "$work/stub/run.2"
edit run '.run_attempt = 1'
check "a new attempt during the wait leaves the run" "sleep 300 " "$(run_case)"
check "the script reads the run again after the wait" "2" "$(wc -l <"$work/stub/run-reads" | tr -d ' ')"

if [ "$failures" -gt 0 ]; then
  echo "$failures checks failed."
  exit 1
fi
