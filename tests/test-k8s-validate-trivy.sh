#!/usr/bin/env bash
# Tests of the step trivy of scripts/k8s-validate.sh. The step reads the ignore file of the input
# TRIVY_IGNORE_FILE and the severities of the input TRIVY_SEVERITY, and no default .trivyignore of the
# caller root (README.md, "k8s-validate.yml"). Run it with `tests/test-k8s-validate-trivy.sh`. It writes
# the caller folder, the rendered objects and the ignore files, so it needs no file of a consumer, and
# it runs with trivy only.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
validate="$root/scripts/k8s-validate.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
caller="$work/caller"
mkdir -p "$caller" "$work/rendered/1-helm-demo" "$work/high/1-helm-demo"

# The ClusterRole manages Secrets, which trivy reports as the finding KSV-0041, a CRITICAL finding.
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

# The Deployment uses the tag latest and no security context, which trivy reports as the findings
# KSV-0014 and KSV-0118, HIGH findings only.
cat >"$work/high/1-helm-demo/Deployment-demo.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: demo
spec:
  selector:
    matchLabels:
      app: demo
  template:
    metadata:
      labels:
        app: demo
    spec:
      containers:
        - name: app
          image: example.com/app:latest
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

# once NAME TEXT: the output of the last run has the line TEXT one time.
once() {
  local count
  count="$(grep -cF -- "$2" "$work/log" || true)"
  if [ "$count" -eq 1 ]; then
    pass "$1"
  else
    fail "$1: the output has $count lines $2"
  fi
}

# trivy_step RENDERED [IGNORE_FILE] [SEVERITY]: the step trivy of the script, from the caller folder,
# with the rendered folder RENDERED, the file IGNORE_FILE as the input trivy-ignorefile and SEVERITY as
# the input TRIVY_SEVERITY. An empty SEVERITY leaves TRIVY_SEVERITY unset.
trivy_step() {
  local rendered="$1" ignore="${2-}" severity="${3-}"
  if [ -n "$severity" ]; then
    env RENDERED="$rendered" TRIVY_IGNORE_FILE="$ignore" TRIVY_SEVERITY="$severity" "$validate" trivy
  else
    env -u TRIVY_SEVERITY RENDERED="$rendered" TRIVY_IGNORE_FILE="$ignore" "$validate" trivy
  fi
}

run 1 "trivy: a caller root .trivyignore hides no finding" trivy_step "$work/rendered"
says "trivy: the step reports the finding of the object" "KSV-0041"
run 0 "trivy: a relative ignore file path applies" trivy_step "$work/rendered" ignore.yaml
run 1 "trivy: a caller root .trivyignore gets a note" trivy_step "$work/rendered"
says "trivy: the note names the file and the input" \
  "The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile."

run 1 "trivy: the default severity fails on a HIGH finding" trivy_step "$work/high"
says "trivy: the default severity reports the HIGH finding" "KSV-0014 (HIGH)"
run 0 "trivy: a HIGH finding passes with TRIVY_SEVERITY=CRITICAL" trivy_step "$work/high" "" CRITICAL
says "trivy: a HIGH finding reaches the log with TRIVY_SEVERITY=CRITICAL" "KSV-0014 (HIGH)"
run 1 "trivy: a CRITICAL finding fails with TRIVY_SEVERITY=CRITICAL" trivy_step "$work/rendered" "" CRITICAL
once "trivy: the CRITICAL finding reaches the log one time with TRIVY_SEVERITY=CRITICAL" "KSV-0041 (CRITICAL)"
run 1 "trivy: a value that the step does not select stops the step" \
  trivy_step "$work/high" "" MEDIUM,HIGH,CRITICAL
says "trivy: the error names MEDIUM,HIGH,CRITICAL" "MEDIUM,HIGH,CRITICAL"
run 1 "trivy: a value that the step does not select stops the step" trivy_step "$work/high" "" CRITCAL
says "trivy: the error names CRITCAL" "CRITCAL"

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
