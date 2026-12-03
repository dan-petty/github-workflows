#!/usr/bin/env bash
# Tests of the step trivy of scripts/k8s-validate.sh. The step reads only the ignore file of the
# input TRIVY_IGNORE_FILE, and no default .trivyignore of the caller root (README.md,
# "k8s-validate.yml"). Run it with `tests/test-k8s-validate-trivy.sh`. It writes the caller folder,
# the rendered object and the ignore files, so it needs no file of a consumer, and it runs with
# trivy only.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
validate="$root/scripts/k8s-validate.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
caller="$work/caller"
mkdir -p "$caller" "$work/rendered/1-helm-demo"

# The ClusterRole manages Secrets, which trivy reports as the finding KSV-0041, a finding of the
# severities HIGH and CRITICAL that the step scans.
cat >"$work/rendered/1-helm-demo/ClusterRole-demo-controller.yaml" <<'EOF'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: demo-controller
rules:
  - apiGroups: [""]
    resources: [secrets]
    verbs: [get, update]
EOF

# The caller root holds the default ignore file of trivy, which names the finding of the object and
# needs no statement and no expiry date.
printf 'KSV-0041\n' >"$caller/.trivyignore"

# The ignore file of the input, in the YAML form of trivy, names the same finding on the file of the
# object, with a statement and an expiry date.
cat >"$caller/ignore.yaml" <<'EOF'
misconfigurations:
  - id: KSV-0041
    paths:
      - "1-helm-demo/ClusterRole-demo-controller.yaml"
    statement: The controller of the test writes Secrets in each namespace.
    expired_at: 2999-12-31
EOF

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

# run WANT NAME COMMAND...: run COMMAND in the caller folder and compare its exit code with WANT.
run() {
  local want="$1" name="$2" got=0
  shift 2
  (cd "$caller" && "$@") >"$work/log" 2>&1 || got=$?
  if [ "$got" -eq "$want" ]; then
    pass "$name"
  else
    fail "$name: exit $got, want $want"
  fi
}

# says NAME TEXT: the output of the last run has the line TEXT.
says() {
  if grep -qF -- "$2" "$work/log"; then
    pass "$1"
  else
    fail "$1: the output has no line $2"
  fi
}

# trivy_step [IGNORE_FILE]: the step trivy of the script, from the caller folder, with the rendered
# folder and the file IGNORE_FILE as the input trivy-ignorefile.
trivy_step() {
  env RENDERED="$work/rendered" TRIVY_IGNORE_FILE="${1-}" "$validate" trivy
}

run 1 "trivy: a caller root .trivyignore hides no finding" trivy_step
says "trivy: the step reports the finding of the object" "KSV-0041"
run 0 "trivy: a relative ignore file path applies" trivy_step ignore.yaml
run 1 "trivy: a caller root .trivyignore gets a note" trivy_step
says "trivy: the note names the file and the input" \
  "The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile."

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
