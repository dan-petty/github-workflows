#!/usr/bin/env bash
# The checks of the reusable workflow .github/workflows/opentofu.yml. Each step of the workflow runs
# one step of this script with the open tools of the repository that holds the code (OpenTofu, tflint
# and trivy, on PATH). A local run, from the root of the repository, gives the same result:
#
#   DIRECTORY=tests/fixtures/opentofu EXAMPLES='tests/fixtures/opentofu/examples/*' \
#     TFLINT_CONFIG=tests/fixtures/opentofu/.tflint.hcl \
#     TRIVY_IGNORE_FILE=tests/fixtures/opentofu/.trivyignore.yaml \
#     mise exec -- scripts/opentofu-check.sh all
#
# Steps:
#   fmt       tofu fmt -check -recursive of DIRECTORY.
#   tflint    tflint --init and tflint --recursive in DIRECTORY, with TFLINT_CONFIG.
#   trivy     trivy config of each example (HIGH and CRITICAL findings), with the values of the file
#             <example>/<name>.tfvars.example when it exists, so trivy can evaluate the expressions that
#             use a variable, and with TRIVY_IGNORE_FILE.
#   validate  tofu init -backend=false and tofu validate of each example.
#   test      the script TEST_SCRIPT of the caller, when it is set.
#   all       each step above, in this order.
#
# Inputs (environment variables). Each path is relative to the current folder, the root of the
# repository:
#   DIRECTORY          the folder of the OpenTofu code. Empty selects the current folder.
#   EXAMPLES           the example folders, one path or pattern on each line. A pattern that matches no
#                      folder fails the step. Empty selects each folder of DIRECTORY/examples/, and a
#                      DIRECTORY with no such folder has no example.
#   TFLINT_CONFIG      a tflint config file. Empty gives tflint the file .tflint.hcl of each folder, as
#                      tflint reads it.
#   TRIVY_IGNORE_FILE  a trivy ignore file (the YAML form of trivy), which trivy config gets with
#                      --ignorefile. It holds the written judgments of the findings that the owner
#                      accepted. Empty gives no ignore file, so trivy reads its default file
#                      .trivyignore of the current folder.
#   TEST_SCRIPT        an executable script of the caller, which the step test runs with the tools on PATH.
#                      Empty runs no script.
set -euo pipefail

# lines TEXT: each line of TEXT that is not empty, with no space at its start or end.
lines() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    if [ -n "$line" ]; then
      printf '%s\n' "$line"
    fi
  done <<<"$1"
}

# note MESSAGE: an annotation in GitHub Actions, else a line on stderr.
note() {
  if [ -n "${GITHUB_ACTIONS-}" ]; then
    echo "::notice title=opentofu-check::$1"
  else
    echo "note: $1" >&2
  fi
}

directory="${DIRECTORY:-.}"
tflint_config="${TFLINT_CONFIG-}"
trivy_ignore_file="${TRIVY_IGNORE_FILE-}"
test_script="${TEST_SCRIPT-}"
root="$PWD"

# The example folders: each folder that a line of EXAMPLES names or matches, in the order of the lines.
examples=()
find_examples() {
  local pattern match found
  local patterns=()
  examples=()
  if [ -n "${EXAMPLES-}" ]; then
    mapfile -t patterns < <(lines "$EXAMPLES")
  else
    patterns=("${directory%/}/examples/*")
  fi
  for pattern in "${patterns[@]}"; do
    found=0
    # compgen -G expands the glob of one pattern, so a space in the pattern does not split it.
    while IFS= read -r match; do
      if [ -d "$match" ]; then
        examples+=("${match%/}")
        found=1
      fi
    done < <(compgen -G "$pattern" || true)
    if [ "$found" -eq 0 ] && [ -n "${EXAMPLES-}" ]; then
      echo "The pattern $pattern of EXAMPLES matches no folder." >&2
      return 1
    fi
  done
}

check_fmt() {
  tofu fmt -check -recursive -diff "$directory"
}

check_tflint() {
  local config=()
  if [ -n "$tflint_config" ]; then
    if [ ! -f "$tflint_config" ]; then
      echo "The tflint config $tflint_config does not exist." >&2
      return 1
    fi
    # tflint resolves a relative config path in each folder of --recursive, so the path is absolute.
    config=(--config "$root/$tflint_config")
  fi
  (
    cd "$directory"
    tflint --init "${config[@]}"
    tflint --recursive "${config[@]}"
  )
}

check_trivy() {
  local example tfvars
  local ignore=()
  if [ -n "$trivy_ignore_file" ]; then
    if [ ! -f "$trivy_ignore_file" ]; then
      echo "The trivy ignore file $trivy_ignore_file does not exist." >&2
      return 1
    fi
    ignore=(--ignorefile "$trivy_ignore_file")
  fi
  find_examples
  if [ "${#examples[@]}" -eq 0 ]; then
    note "No example folder: the step trivy checks nothing."
    return 0
  fi
  for example in "${examples[@]}"; do
    echo "trivy config $example"
    local vars=()
    tfvars="$example/$(basename "$example").tfvars.example"
    if [ -f "$tfvars" ]; then
      vars=(--tf-vars "$tfvars")
    fi
    # --skip-dirs keeps the module copies of a local tofu init out of the scan. trivy downloads and
    # scans the registry modules that the example calls.
    trivy config --exit-code 1 --severity HIGH,CRITICAL "${ignore[@]}" --skip-dirs '**/.terraform' \
      "${vars[@]}" "$example"
  done
}

check_validate() {
  local example
  find_examples
  if [ "${#examples[@]}" -eq 0 ]; then
    note "No example folder: the step validate checks nothing."
    return 0
  fi
  for example in "${examples[@]}"; do
    echo "tofu validate $example"
    tofu -chdir="$example" init -backend=false -input=false
    tofu -chdir="$example" validate
  done
}

check_test() {
  if [ -z "$test_script" ]; then
    return 0
  fi
  if [ ! -f "$test_script" ] || [ ! -x "$test_script" ]; then
    echo "The test script $test_script is not an executable file." >&2
    return 1
  fi
  "$root/$test_script"
}

if [ "$#" -eq 0 ]; then
  echo "Usage: $0 fmt|tflint|trivy|validate|test|all..." >&2
  exit 2
fi
for step in "$@"; do
  case "$step" in
    fmt) check_fmt ;;
    tflint) check_tflint ;;
    trivy) check_trivy ;;
    validate) check_validate ;;
    test) check_test ;;
    all)
      check_fmt
      check_tflint
      check_trivy
      check_validate
      check_test
      ;;
    *)
      echo "Unknown step $step. Usage: $0 fmt|tflint|trivy|validate|test|all..." >&2
      exit 2
      ;;
  esac
done
