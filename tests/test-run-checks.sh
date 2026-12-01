#!/usr/bin/env bash
# Tests of scripts/run-checks.sh, which the job "Repository checks" of the reusable workflow
# .github/workflows/k8s-validate.yml runs. Run it with `tests/test-run-checks.sh`. It needs make and
# the GNU timeout of coreutils, and no other tool.
#
# The cases: the lines run in order, as make targets and as scripts of the folder; the first failed
# line stops the run, and the output names it with its exit status; a line that runs longer than
# its minutes is stopped and named; and a bad line stops the run before any line runs. The folder
# of each case is a fresh folder that the test writes, so it needs no file of a consumer. The
# folder is in the temporary folder of the system, which the system cleans.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
runner="$root/scripts/run-checks.sh"
work="$(mktemp -d)"
failures=0
cases=0

pass() {
  cases=$((cases + 1))
  echo "ok   $1"
}

fail() {
  cases=$((cases + 1))
  failures=$((failures + 1))
  echo "FAIL $1"
  sed 's/^/     /' "$work/log" | tail -20
}

# run WANT NAME LINES: run the script on the folder $work/repo with LINES and compare the exit code
# with WANT.
run() {
  local want="$1" name="$2" lines="$3" got=0
  : >"$work/repo/order"
  "$runner" "$work/repo" "$lines" >"$work/log" 2>&1 || got=$?
  if [ "$got" -eq "$want" ]; then
    pass "$name"
  else
    fail "$name: exit $got, want $want"
  fi
}

# says NAME TEXT: the output of the last run has the text TEXT.
says() {
  if grep -qF -- "$2" "$work/log"; then
    pass "$1"
  else
    fail "$1: the output has no text $2"
  fi
}

# ran NAME WANT: the targets and scripts that ran, in order, are WANT (words on one line).
ran() {
  local got
  got="$(tr '\n' ' ' <"$work/repo/order" | sed 's/ $//')"
  if [ "$got" = "$2" ]; then
    pass "$1"
  else
    fail "$1: ran '$got', want '$2'"
  fi
}

mkdir -p "$work/repo/scripts"
cat >"$work/repo/Makefile" <<'MAKE'
.PHONY: first second broken slow
first:
	@echo first >>order
second:
	@echo second >>order
broken:
	@echo broken >>order
	@exit 7
slow:
	@echo slow >>order
	@sleep 30
MAKE
printf '#!/bin/sh\necho script-ok >>order\n' >"$work/repo/scripts/ok.sh"
printf '#!/bin/sh\necho script-bad >>order\nexit 3\n' >"$work/repo/scripts/bad.sh"
printf '#!/bin/sh\necho no-exec >>order\n' >"$work/repo/scripts/plain.sh"
chmod +x "$work/repo/scripts/ok.sh" "$work/repo/scripts/bad.sh"

run 0 "two targets pass" $'first\nsecond'
ran "two targets run in the order of the lines" "first second"

run 0 "a target, a script and a minutes value pass" $'first 2\nscripts/ok.sh 1\n\nsecond'
ran "a script runs between two targets, and a blank line is skipped" "first script-ok second"
says "each run is a group of the log" "::group::make first"

run 1 "a failed target fails the run" $'first\nbroken\nsecond'
ran "the failed target stops the later lines" "first broken"
# make ends with the status 2 when a recipe fails, and its own line shows the status of the recipe.
says "the output names the failed target" "::error title=Check failed::broken failed with exit status 2"
says "the output keeps the line of make" "Error 7"

run 1 "a failed script fails the run" $'scripts/bad.sh\nsecond'
ran "the failed script stops the later lines" "script-bad"
says "the output names the failed script" "::error title=Check failed::scripts/bad.sh failed with exit status 3"

run 1 "a target that runs too long fails the run" $'slow 0.02\nsecond'
ran "the stopped target stops the later lines" "slow"
says "the output names the stopped target" "::error title=Check failed::slow timed out after 0.02 minutes"

run 1 "a target that make does not know fails the run" $'first\nmissing'
says "the output names the unknown target" "::error title=Check failed::missing failed with exit status 2"

run 1 "a bad minutes value stops the run" $'first\nsecond abc'
ran "no line runs after a bad line" ""
says "the output names the bad line" "second abc"

run 1 "a line with three words stops the run" $'first 1 2'
ran "no line runs after a line with three words" ""

run 1 "a script path out of the folder stops the run" $'first\n../outside.sh'
ran "no line runs after a path out of the folder" ""

run 1 "an absolute path stops the run" $'first\n/bin/true'
ran "no line runs after an absolute path" ""

run 1 "a name that starts with a dash stops the run" $'-n'
ran "no line runs after a dash name" ""

run 1 "a script that is not executable stops the run" $'first\nscripts/plain.sh'
ran "no line runs after a script that is not executable" ""
says "the output names the script that is not executable" "scripts/plain.sh is not an executable file"

run 1 "no line stops the run" $'\n\n'
says "the output says that no check was given" "no check was given"

got=0
"$runner" "$work/missing" "first" >"$work/log" 2>&1 || got=$?
if [ "$got" -eq 1 ]; then
  pass "a folder that does not exist stops the run"
else
  fail "a folder that does not exist: exit $got, want 1"
fi

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
