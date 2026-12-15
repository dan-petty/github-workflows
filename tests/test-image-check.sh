#!/usr/bin/env bash
# Tests of scripts/image-check.sh, the steps of the reusable workflow image.yml. The test puts a fake
# docker on PATH. The fake answers `docker buildx bake --print` with one tag for each target, writes a
# SARIF file for `docker run` of the Trivy image, and logs each call. So the test needs no Docker
# daemon and no network. Run it from any folder with `tests/test-image-check.sh`. It needs jq.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$root/scripts/image-check.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# The fake docker. FAKE_TRIVY_FAIL holds the targets whose scan finds a defect: Trivy then exits with
# the value of --exit-code, so a scan with --exit-code 0 exits 0.
mkdir -p "$work/bin"
cat >"$work/bin/docker" <<'EOF_DOCKER'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_DOCKER_LOG"
case "$1 $2" in
  "buildx bake")
    printf '{"target":{'
    sep=""
    seen=0
    for arg in "$@"; do
      if [ "$seen" = 1 ]; then
        printf '%s"%s":{"tags":["example.com/test/%s:ci"]}' "$sep" "$arg" "$arg"
        sep=","
      fi
      if [ "$arg" = "--print" ]; then seen=1; fi
    done
    printf '}}\n'
    ;;
  "buildx build")
    case " $* " in *" --target gamma-smoke "*) exit 1 ;; esac
    ;;
esac
if [ "$1" = "run" ]; then
  out="" file="" code=1 format=""
  args=("$@")
  for ((i = 0; i < ${#args[@]}; i++)); do
    case "${args[i]}" in
      *:/out) out="${args[i]%:/out}" ;;
      --output) file="${args[i + 1]#/out/}" ;;
      --exit-code) code="${args[i + 1]}" ;;
      --format) format="${args[i + 1]}" ;;
    esac
  done
  if [ "$format" = "table" ]; then
    printf 'TABLE %s\n' "${args[${#args[@]}-1]}"
  elif [ -n "$file" ]; then
    printf '{"version":"2.1.0","runs":[{"tool":{"driver":{"name":"Trivy"}},"results":[]}]}\n' >"$out/$file"
    target="${file%.sarif}"
    case " ${FAKE_TRIVY_FAIL-} " in *" $target "*) exit "$code" ;; esac
  fi
fi
exit 0
EOF_DOCKER
chmod +x "$work/bin/docker"
export PATH="$work/bin:$PATH"
export FAKE_DOCKER_LOG="$work/docker.log"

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
  sed 's/^/     /' "$work/out" 2>/dev/null | tail -20
}

# run_step NAME STEP: run one step in a fresh caller folder with the environment of the case. It
# keeps the output in $work/out and the exit status in $status.
run_step() {
  status=0
  (
    cd "$caller"
    export STATE_DIR=".image-check" BAKE_FILE="docker-bake.hcl"
    export TRIVY_IMAGE="ghcr.io/aquasecurity/trivy:0.0.0@sha256:0000000000000000000000000000000000000000000000000000000000000000"
    "$script" "$1"
  ) >"$work/out" 2>&1 || status=$?
}

new_caller() {
  caller="$work/caller-$cases-$RANDOM"
  mkdir -p "$caller"
  : >"$FAKE_DOCKER_LOG"
  unset TARGETS SMOKE_DOCKERFILE SMOKE_COMMAND REPORT_ONLY_TARGETS FAKE_TRIVY_FAIL TRIVY_IGNORE_FILE
}

expect_ok() {
  if [ "$status" = 0 ]; then pass "$1"; else fail "$1 (exit $status)"; fi
}

expect_fail() {
  if [ "$status" != 0 ]; then pass "$1"; else fail "$1 (exit 0)"; fi
}

expect_log() {
  if grep -qF -- "$2" "$FAKE_DOCKER_LOG"; then pass "$1"; else fail "$1: no '$2' in the docker log"; fi
}

expect_no_log() {
  if grep -qF -- "$2" "$FAKE_DOCKER_LOG"; then fail "$1: '$2' in the docker log"; else pass "$1"; fi
}

expect_log_match() {
  if grep -Eq -- "$2" "$FAKE_DOCKER_LOG"; then pass "$1"; else fail "$1: no line of the docker log matches '$2'"; fi
}

# The tag of each target comes from the output of `docker buildx bake --print`.
new_caller
export TARGETS=$'alpha\nbeta-app'
run_step tags
expect_ok "tags: the step exits 0"
expect_log "tags: bake prints the targets" "buildx bake --file docker-bake.hcl --print alpha beta-app"
if [ "$(cat "$caller/.image-check/tags" 2>/dev/null)" = $'alpha\texample.com/test/alpha:ci\nbeta-app\texample.com/test/beta-app:ci' ]; then
  pass "tags: one tag for each target"
else
  fail "tags: one tag for each target"
fi

# A target name with a character that no variable name or file name takes fails.
new_caller
export TARGETS='alpha;rm'
run_step tags
expect_fail "tags: a target name with a semicolon fails"
new_caller
export TARGETS=''
run_step tags
expect_fail "tags: no target fails"

# The smoke stage: one build of the stage <target>-smoke with the argument <TARGET>_IMAGE.
new_caller
export TARGETS=$'alpha\nbeta-app' SMOKE_DOCKERFILE=smoke.Dockerfile
run_step tags
run_step smoke-build
expect_ok "smoke-build: the step exits 0"
expect_log "smoke-build: stage of the first target" "--target alpha-smoke --build-arg ALPHA_IMAGE=example.com/test/alpha:ci"
expect_log "smoke-build: upper case and underscore in the argument" "--target beta-app-smoke --build-arg BETA_APP_IMAGE=example.com/test/beta-app:ci"
expect_log "smoke-build: the default builder reads the loaded image" "buildx build --builder default"

new_caller
export TARGETS=alpha SMOKE_DOCKERFILE=''
run_step tags
run_step smoke-build
expect_ok "smoke-build: no smoke Dockerfile is no work"
expect_no_log "smoke-build: no smoke Dockerfile builds nothing" "buildx build"

new_caller
export TARGETS=$'alpha\ngamma' SMOKE_DOCKERFILE=smoke.Dockerfile
run_step tags
run_step smoke-build
expect_fail "smoke-build: a failed build of a stage fails the step"

# The smoke command runs once for each target with TARGET and IMAGE_REF, from the caller folder.
new_caller
# shellcheck disable=SC2016 # The command reads its variables when the script runs it.
export TARGETS=$'alpha\nbeta-app' SMOKE_COMMAND='echo "$TARGET $IMAGE_REF $PWD" >>smoke.out'
run_step tags
run_step smoke-command
expect_ok "smoke-command: the step exits 0"
if [ "$(cat "$caller/smoke.out" 2>/dev/null)" = "alpha example.com/test/alpha:ci $caller"$'\n'"beta-app example.com/test/beta-app:ci $caller" ]; then
  pass "smoke-command: one run for each target with TARGET and IMAGE_REF"
else
  fail "smoke-command: one run for each target with TARGET and IMAGE_REF"
fi
new_caller
export TARGETS=alpha SMOKE_COMMAND='exit 3'
run_step tags
run_step smoke-command
expect_fail "smoke-command: a failed command fails the step"
new_caller
export TARGETS=alpha SMOKE_COMMAND=''
run_step tags
run_step smoke-command
expect_ok "smoke-command: no command is no work"

# The scan: one SARIF file for each target with the id trivy-image-<target>/, the exit code 0 for a
# report-only target, and the failure of a gate scan only in the step gate.
new_caller
export TARGETS=$'alpha\nbeta-app' REPORT_ONLY_TARGETS=alpha FAKE_TRIVY_FAIL='alpha beta-app'
run_step tags
run_step scan
expect_ok "scan: a failed gate scan does not fail the step"
# The job log, not only the docker log, shows the exit code of each scan.
if grep -qF "image-check: scan alpha with --exit-code 0" "$work/out" &&
  grep -qF "image-check: scan beta-app with --exit-code 1" "$work/out"; then
  pass "scan: the job log shows the exit code of each target"
else
  fail "scan: the job log shows the exit code of each target"
fi
for target in alpha beta-app; do
  id="$(jq -r '.runs[0].automationDetails.id' "$caller/.image-check/sarif/$target.sarif" 2>/dev/null || true)"
  if [ "$id" = "trivy-image-$target/" ]; then
    pass "scan: SARIF id of $target"
  else
    fail "scan: SARIF id of $target is '$id'"
  fi
done
expect_log "scan: the image is pinned by digest" "@sha256:0000"
expect_log "scan: a report-only target exits 0" "--exit-code 0"
expect_log "scan: a gate target exits 1" "--exit-code 1"
expect_log "scan: the scan reads the local image" "--image-src docker"
expect_log "scan: one download of the database" "--download-db-only"
expect_no_log "scan: no ignore file when the caller has none" "--ignorefile"
expect_log "scan: --config /dev/null on the database download" "image --config /dev/null --download-db-only"
for target in alpha beta-app; do
  expect_log_match "scan: --config /dev/null on the SARIF scan of $target" \
    "image .*--config /dev/null.*--format sarif --output /out/$target\.sarif"
  expect_log_match "scan: --scanners vuln on the SARIF scan of $target" \
    "image .*--scanners vuln.*--format sarif --output /out/$target\.sarif"
  expect_log_match "scan: --ignore-unfixed on the SARIF scan of $target" \
    "image .*--ignore-unfixed.*--format sarif --output /out/$target\.sarif"
done
expect_log_match "scan: --config /dev/null on the table scan of beta-app" \
  "image .*--config /dev/null.*--format table"
expect_log_match "scan: --scanners vuln on the table scan of beta-app" \
  "image .*--scanners vuln.*--format table"
expect_log_match "scan: --ignore-unfixed on the table scan of beta-app" \
  "image .*--ignore-unfixed.*--format table"
if [ "$(grep -cE -- 'image .*--format table' "$FAKE_DOCKER_LOG")" = 1 ] &&
  grep -E -- 'image .*--format table' "$FAKE_DOCKER_LOG" | grep -qF -- "example.com/test/beta-app:ci" &&
  ! grep -E -- 'image .*--format table' "$FAKE_DOCKER_LOG" | grep -qF -- "--output"; then
  pass "scan: one table scan, for beta-app, with no --output"
else
  fail "scan: one table scan, for beta-app, with no --output"
fi
if grep -E -- 'image .*--format table' "$FAKE_DOCKER_LOG" | grep -qF -- "example.com/test/alpha:ci"; then
  fail "scan: no table scan of the report-only target alpha"
else
  pass "scan: no table scan of the report-only target alpha"
fi
if grep -qxF -- "TABLE example.com/test/beta-app:ci" "$work/out"; then
  pass "scan: the step output holds the findings table of beta-app"
else
  fail "scan: the step output holds the findings table of beta-app"
fi
if [ "$(cat "$caller/.image-check/status/alpha" 2>/dev/null)" = 0 ]; then
  pass "scan: the status file of alpha holds 0"
else
  fail "scan: the status file of alpha holds 0"
fi
if [ "$(cat "$caller/.image-check/status/beta-app" 2>/dev/null)" = 1 ]; then
  pass "scan: the status file of beta-app holds 1"
else
  fail "scan: the status file of beta-app holds 1"
fi
run_step gate
expect_fail "gate: a failed gate scan fails the job"
if grep -qF "beta-app" "$work/out" && ! grep -qF "alpha" "$work/out"; then
  pass "gate: the message names the gate target only"
else
  fail "gate: the message names the gate target only"
fi

new_caller
export TARGETS=$'alpha\nbeta-app' REPORT_ONLY_TARGETS=alpha FAKE_TRIVY_FAIL='alpha'
run_step tags
run_step scan
run_step gate
expect_ok "gate: a report-only target with findings passes"

new_caller
export TARGETS=alpha
run_step tags
run_step gate
expect_fail "gate: a missing scan result fails the job"

new_caller
export TARGETS=alpha
printf 'misconfigurations: []\n' >"$caller/.trivyignore.yaml"
run_step tags
run_step scan
expect_log "scan: the ignore file of the caller" "--ignorefile /work/.trivyignore.yaml"

echo
echo "$cases cases, $failures failed"
[ "$failures" = 0 ]
