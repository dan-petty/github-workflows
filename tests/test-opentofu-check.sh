#!/usr/bin/env bash
# Tests of scripts/opentofu-check.sh. Run it with `mise exec -- tests/test-opentofu-check.sh`. It runs
# the script with tofu, tflint and trivy.
#
# The cases: the fixture of tests/fixtures/opentofu/ passes each step; each step fails on a defect
# that it must find (a file that tofu fmt would change, a variable with no description, a trivy
# finding, an example that tofu validate refuses); a trivy ignore file admits only the finding that it
# names; the test script of the caller runs and its failure fails the step; and a pattern of examples
# that matches no folder fails. The tests write the defects into a copy of the fixture, and need no
# file of a consumer, no cloud credential and no provider of a registry.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
check="$root/scripts/opentofu-check.sh"
fixture="$root/tests/fixtures/opentofu"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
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
  if [ -f "$work/log" ]; then
    sed 's/^/     /' "$work/log" | tail -20
  fi
}

# run WANT NAME COMMAND...: run COMMAND and compare its exit code with WANT (0 or "fail", which is
# any other code).
run() {
  local want="$1" name="$2" got=0
  shift 2
  "$@" >"$work/log" 2>&1 || got=$?
  if { [ "$want" = 0 ] && [ "$got" -eq 0 ]; } || { [ "$want" = fail ] && [ "$got" -ne 0 ]; }; then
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

# copy NAME: a new copy of the fixture, at $work/NAME.
copy() {
  mkdir -p "$work/$1"
  cp -R "$fixture/." "$work/$1/"
}

# inside NAME COMMAND...: run COMMAND inside the folder $work/NAME, as a caller runs the script in the root
# of its checkout.
inside() {
  local dir="$work/$1"
  shift
  (cd "$dir" && env "$@")
}

# The fixture is a whole repository for these runs: its module is the directory, and its example
# is the one folder of examples/.
copy good
run 0 "the fixture passes each step" inside good DIRECTORY=. TFLINT_CONFIG=.tflint.hcl \
  TRIVY_IGNORE_FILE=.trivyignore.yaml TEST_SCRIPT=./test.sh "$check" all
run 0 "the steps run with the defaults of an empty input" inside good "$check" fmt tflint trivy validate
runs="$(grep -c '^tofu validate ' "$work/log" || true)"
if [ "$runs" -eq 1 ]; then
  pass "the steps trivy and validate give each example one run"
else
  fail "the steps trivy and validate give each example one run: $runs runs of tofu validate"
fi

copy format
printf 'variable "other" {\n    description = "x"\n type = string\n}\n' >"$work/format/modules/example/other.tf"
run fail "a file that tofu fmt would change fails the step fmt" inside format "$check" fmt
says "the step fmt names the file" "other.tf"

copy lint
printf 'variable "other" {\n  type = string\n}\n' >"$work/lint/modules/example/other.tf"
run fail "a variable with no description fails the step tflint" inside lint TFLINT_CONFIG=.tflint.hcl "$check" tflint
says "the step tflint names the rule" "terraform_documented_variables"

# A security group that is open to the internet, which trivy rates CRITICAL. The step trivy reads the
# files and calls no provider, so this needs no registry.
copy finding
mkdir -p "$work/finding/examples/open"
cat >"$work/finding/examples/open/main.tf" <<'TF'
resource "aws_security_group" "open" {
  description = "Open to the internet"
  ingress {
    description = "All traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
TF
run fail "a trivy finding fails the step trivy" inside finding DIRECTORY=. "$check" trivy
says "the step trivy names the finding" "AWS-0107"
cat >"$work/finding/ignore.yaml" <<'YAML'
misconfigurations:
  - id: AWS-0107
    statement: Test entry for the ignore file
    expired_at: 2099-01-01
  - id: AWS-0124
    statement: Test entry for the ignore file
    expired_at: 2099-01-01
YAML
run 0 "the ignore file admits the findings that it names" inside finding TRIVY_IGNORE_FILE=ignore.yaml "$check" trivy
run fail "an ignore file that does not exist fails the step trivy" inside finding TRIVY_IGNORE_FILE=missing.yaml "$check" trivy

copy invalid
printf 'module "extra" {\n  source = "../../modules/example"\n}\n' >"$work/invalid/examples/example/extra.tf"
run fail "an example that tofu validate refuses fails the step validate" inside invalid "$check" validate
says "the step validate names the missing argument" "name"

copy tested
printf '#!/usr/bin/env bash\necho ran-the-test-script\nexit 3\n' >"$work/tested/failing.sh"
chmod +x "$work/tested/failing.sh"
run fail "a test script that fails fails the step test" inside tested TEST_SCRIPT=./failing.sh "$check" test
says "the step test runs the script of the caller" "ran-the-test-script"
run 0 "an empty input TEST_SCRIPT runs no script" inside tested "$check" test
run fail "a test script that is not a file fails the step test" inside tested TEST_SCRIPT=missing.sh "$check" test

# The folder of the module and the examples are paths below the root of the checkout of the caller.
mkdir -p "$work/nested"
cp -R "$fixture" "$work/nested/tf"
run 0 "a directory below the root passes each step" inside nested DIRECTORY=tf EXAMPLES='tf/examples/*' \
  TFLINT_CONFIG=tf/.tflint.hcl TRIVY_IGNORE_FILE=tf/.trivyignore.yaml "$check" all
run fail "a pattern of examples that matches no folder fails" inside nested DIRECTORY=tf EXAMPLES='tf/none/*' \
  "$check" validate
run 0 "a directory with no examples folder skips the steps of the examples" inside nested DIRECTORY=tf/modules \
  "$check" trivy validate

# A folder name with a space stays one path in the default pattern and in a line of EXAMPLES.
mkdir -p "$work/spaced/my tf"
cp -R "$fixture/." "$work/spaced/my tf/"
run 0 "a directory with a space passes the steps of the examples" inside spaced DIRECTORY="my tf" "$check" fmt trivy validate
runs="$(grep -c '^tofu validate ' "$work/log" || true)"
if [ "$runs" -eq 1 ]; then
  pass "a directory with a space gives its example one run"
else
  fail "a directory with a space gives its example one run: $runs runs of tofu validate"
fi
run 0 "a pattern of examples with a space passes" inside spaced DIRECTORY="my tf" EXAMPLES='my tf/examples/*' "$check" validate
runs="$(grep -c '^tofu validate ' "$work/log" || true)"
if [ "$runs" -eq 1 ]; then
  pass "a pattern of examples with a space gives its example one run"
else
  fail "a pattern of examples with a space gives its example one run: $runs runs of tofu validate"
fi

run fail "an unknown step fails" inside good "$check" nothing

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
