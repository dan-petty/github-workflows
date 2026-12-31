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

# The fake docker. FAKE_TRIVY_FAIL holds the targets with a CRITICAL defect and FAKE_TRIVY_HIGH the
# targets with a HIGH defect only: a scan whose --severity holds that word finds it, writes a result
# to its SARIF file and exits with the value of --exit-code, so a scan with --exit-code 0 exits 0.
# FAKE_TRIVY_BROKEN holds the targets whose scan cannot run. The fake reads the host cache
# directory mounted at /cache: on --download-db-only and --download-java-db-only it does what Trivy does.
# It keeps a database whose NextUpdate is later than now, and writes a new one in place of each other.
# FAKE_REGISTRY_DOWN=1 fails each download. A scan whose host cache holds no database fails. With FAKE_TRIVY_SLOW=1 a scan takes a lock in its host cache
# directory and sleeps 6 seconds; a scan that cannot take the lock sleeps 5 seconds, writes no SARIF
# file and exits 1 with the cache lock error of Trivy.
mkdir -p "$work/bin"
cat >"$work/bin/docker" <<'EOF_DOCKER'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_DOCKER_LOG"
case "$1 $2" in
  "info --format")
    if [ "${FAKE_DOCKER_INFO_BROKEN-}" = 1 ]; then
      echo "Cannot connect to the Docker daemon" >&2
      exit 1
    fi
    printf '%s\n' "${FAKE_DOCKER_STORE-}"
    ;;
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
  out="" file="" code=1 format="" cache="" severity=""
  args=("$@")
  for ((i = 0; i < ${#args[@]}; i++)); do
    case "${args[i]}" in
      *:/out) out="${args[i]%:/out}" ;;
      *:/cache) cache="${args[i]%:/cache}" ;;
      --output) file="${args[i + 1]#/out/}" ;;
      --exit-code) code="${args[i + 1]}" ;;
      --format) format="${args[i + 1]}" ;;
      --severity) severity="${args[i + 1]}" ;;
    esac
  done
  case " $* " in
    *" --download-db-only "* | *" --download-java-db-only "*)
      kind=db name=trivy.db
      case " $* " in *" --download-java-db-only "*) kind=java-db name=trivy-java.db ;; esac
      next="$(jq -r '.NextUpdate // ""' "$cache/$kind/metadata.json" 2>/dev/null || true)"
      if [ -f "$cache/$kind/$name" ] && [[ "$next" > "$(date -u +%Y-%m-%dT%H:%M:%SZ)" ]]; then exit 0; fi
      if [ "${FAKE_REGISTRY_DOWN-}" = 1 ]; then
        echo "FATAL failed to download the $kind" >&2
        exit 1
      fi
      echo "DOWNLOAD $kind" >>"$FAKE_DOCKER_LOG"
      mkdir -p "$cache/$kind"
      echo new >"$cache/$kind/$name.new"
      mv "$cache/$kind/$name.new" "$cache/$kind/$name"
      printf '{"Version":2,"NextUpdate":"2999-01-01T00:00:00Z"}\n' >"$cache/$kind/metadata.json"
      exit 0
      ;;
  esac
  if [ ! -f "$cache/db/trivy.db" ] || [ ! -f "$cache/db/metadata.json" ]; then
    echo "ERROR cache $cache holds no database" >&2
    exit 1
  fi
  if [ "${FAKE_TRIVY_SLOW-}" = 1 ]; then
    if ! mkdir "$cache/.lock" 2>/dev/null; then
      sleep 5
      echo "FATAL Fatal error cache may be in use by another process: timeout" >&2
      exit 1
    fi
    trap 'rmdir "$cache/.lock" 2>/dev/null || true' EXIT
    sleep 6
  fi
  image="${args[${#args[@]}-1]}"
  target="${image##*/}"
  target="${target%:*}"
  case " ${FAKE_TRIVY_BROKEN-} " in *" $target "*) exit 1 ;; esac
  found=""
  case " ${FAKE_TRIVY_HIGH-} " in *" $target "*) found=HIGH ;; esac
  case " ${FAKE_TRIVY_FAIL-} " in *" $target "*) found=CRITICAL ;; esac
  case ",$severity," in *",$found,"*) ;; *) found="" ;; esac
  if [ "$format" = "table" ] && [ -z "$file" ]; then
    printf 'TABLE %s\n' "$image"
  elif [ "$format" = "sarif" ]; then
    results=""
    if [ -n "$found" ]; then results='{"ruleId":"CVE-2000-0001"}'; fi
    printf '{"version":"2.1.0","runs":[{"tool":{"driver":{"name":"Trivy"}},"results":[%s]}]}\n' "$results" >"$out/$file"
  fi
  if [ -n "$found" ]; then exit "$code"; fi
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
  unset TARGETS SMOKE_DOCKERFILE SMOKE_COMMAND REPORT_ONLY_TARGETS TRIVY_IGNORE_FILE GATE_SEVERITY
  unset FAKE_TRIVY_FAIL FAKE_TRIVY_HIGH FAKE_TRIVY_BROKEN FAKE_TRIVY_SLOW
  unset FAKE_DOCKER_STORE FAKE_DOCKER_INFO_BROKEN FAKE_REGISTRY_DOWN TRIVY_DB_DIR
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

# The Buildx driver of the build comes from the image store of the Docker Engine. With the
# containerd image store the builder of the engine reads a registry cache and copies no tar file.
# The graph driver store of an upgraded engine cannot, so it keeps the builder container.
new_caller
export FAKE_DOCKER_STORE='[["driver-type","io.containerd.snapshotter.v1"]]'
run_step driver
expect_ok "driver: the step exits 0"
if grep -qxF "driver=docker" "$work/out"; then
  pass "driver: the containerd image store selects the docker driver"
else
  fail "driver: the containerd image store selects the docker driver"
fi
new_caller
export FAKE_DOCKER_STORE='[["Backing Filesystem","extfs"],["Supports d_type","true"]]'
run_step driver
expect_ok "driver: the step exits 0 with the graph driver store"
if grep -qxF "driver=docker-container" "$work/out"; then
  pass "driver: the graph driver store selects the docker-container driver"
else
  fail "driver: the graph driver store selects the docker-container driver"
fi
new_caller
export FAKE_DOCKER_INFO_BROKEN=1
run_step driver
expect_fail "driver: an engine that does not answer fails the step"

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
# The findings table is the table scan with no --output. The gate scan writes to /dev/null.
tables() { grep -E -- 'image .*--format table' "$FAKE_DOCKER_LOG" | grep -vF -- "--output" || true; }
if [ "$(tables | grep -c .)" = 2 ] && tables | grep -qF -- "example.com/test/alpha:ci" &&
  tables | grep -qF -- "example.com/test/beta-app:ci"; then
  pass "scan: one table scan for each target with a finding, also the report-only one, with no --output"
else
  fail "scan: one table scan for each target with a finding, also the report-only one, with no --output"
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

# The default gate severity is HIGH,CRITICAL: a HIGH defect fails the job.
new_caller
export TARGETS=alpha FAKE_TRIVY_HIGH=alpha
run_step tags
run_step scan
run_step gate
expect_fail "gate severity: the default fails on a HIGH defect"

# GATE_SEVERITY=CRITICAL: a HIGH defect reaches the SARIF file and the table, and the job passes.
new_caller
export TARGETS=$'alpha\nbeta-app' GATE_SEVERITY=CRITICAL FAKE_TRIVY_HIGH='alpha beta-app'
run_step tags
run_step scan
for target in alpha beta-app; do
  expect_log_match "gate severity: the SARIF scan of $target reports HIGH,CRITICAL" \
    "image .*--severity HIGH,CRITICAL .*--format sarif --output /out/$target\.sarif"
  expect_log_match "gate severity: the gate scan of $target reads CRITICAL" \
    "image .*--severity CRITICAL --exit-code 1 .*test/$target:ci"
  if [ "$(jq '[.runs[].results[]] | length' "$caller/.image-check/sarif/$target.sarif")" = 1 ]; then
    pass "gate severity: the SARIF file of $target holds the HIGH finding"
  else
    fail "gate severity: the SARIF file of $target holds the HIGH finding"
  fi
  if grep -qxF -- "TABLE example.com/test/$target:ci" "$work/out"; then
    pass "gate severity: the step output holds the findings table of $target"
  else
    fail "gate severity: the step output holds the findings table of $target"
  fi
done
run_step gate
expect_ok "gate severity: CRITICAL passes a target with HIGH findings only"

new_caller
export TARGETS=$'alpha\nbeta-app' GATE_SEVERITY=CRITICAL FAKE_TRIVY_FAIL=beta-app
run_step tags
run_step scan
run_step gate
expect_fail "gate severity: CRITICAL fails a target with a CRITICAL finding"
if grep -qF "beta-app" "$work/out" && ! grep -qF "alpha" "$work/out"; then
  pass "gate severity: the message names the target with the CRITICAL finding only"
else
  fail "gate severity: the message names the target with the CRITICAL finding only"
fi

# A gate severity that the report scan does not cover fails the scan step with its reason.
for severity in MEDIUM,HIGH,CRITICAL HIGH CRITCAL; do
  new_caller
  export TARGETS=alpha GATE_SEVERITY=$severity
  run_step tags
  run_step scan
  expect_fail "gate severity: $severity fails the scan step"
  if grep -qF "GATE_SEVERITY '$severity'" "$work/out"; then
    pass "gate severity: the message of $severity names the value"
  else
    fail "gate severity: the message of $severity names the value"
  fi
done

# A scan that cannot run fails the job, also for a report-only target.
new_caller
export TARGETS=alpha REPORT_ONLY_TARGETS=alpha GATE_SEVERITY=CRITICAL FAKE_TRIVY_BROKEN=alpha
run_step tags
run_step scan
run_step gate
expect_fail "gate: a scan that cannot run fails the job"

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

# The copies of the databases that trivy-db.yml keeps. A valid copy gives no download, an old copy or no
# copy gives one, and no valid database fails the step, also when an old copy is there.
db_copy() { # KIND FILE NEXT_UPDATE
  export TRIVY_DB_DIR="$caller/copies"
  mkdir -p "$TRIVY_DB_DIR/$1"
  echo copy >"$TRIVY_DB_DIR/$1/$2"
  printf '{"Version":2,"NextUpdate":"%s"}\n' "$3" >"$TRIVY_DB_DIR/$1/metadata.json"
}
expect_db() { # NAME KIND/FILE TEXT
  local target
  for target in alpha beta-app; do
    if [ "$(cat "$caller/.image-check/trivy-caches/$target/$2" 2>/dev/null)" = "$3" ]; then
      pass "$1 ($target)"
    else
      fail "$1 ($target)"
    fi
  done
}
valid=2999-01-01T00:00:00Z
old=2001-01-01T00:00:00Z

new_caller
export TARGETS=$'alpha\nbeta-app' FAKE_REGISTRY_DOWN=1
db_copy db trivy.db "$valid"
db_copy java-db trivy-java.db "$valid"
run_step tags
run_step scan
expect_ok "databases: valid copies need no registry"
expect_no_log "databases: valid copies give no download" "DOWNLOAD"
expect_db "databases: each target reads the copy" db/trivy.db copy
expect_db "databases: each target reads the copy of the Java database" java-db/trivy-java.db copy
if grep -qF "image-check: the database db: {\"Version\":2,\"NextUpdate\":\"$valid\"}" "$work/out"; then
  pass "databases: the job log names the age of the database"
else
  fail "databases: the job log names the age of the database"
fi
run_step gate
expect_ok "databases: the gate passes with valid copies"

new_caller
export TARGETS=$'alpha\nbeta-app'
db_copy db trivy.db "$old"
run_step tags
run_step scan
expect_ok "databases: an old copy does not fail the step"
if [ "$(grep -cF "DOWNLOAD db" "$FAKE_DOCKER_LOG")" = 1 ]; then
  pass "databases: an old copy gives one download for all targets"
else
  fail "databases: an old copy gives one download for all targets"
fi
expect_db "databases: no target reads an old copy" db/trivy.db new

new_caller
export TARGETS=$'alpha\nbeta-app' FAKE_REGISTRY_DOWN=1
db_copy db trivy.db "$old"
run_step tags
run_step scan
expect_fail "databases: an old copy and no registry fail the step"
expect_no_log "databases: an old copy and no registry scan nothing" "--format sarif"
run_step gate
expect_fail "databases: the gate then fails too"

new_caller
export TARGETS=$'alpha\nbeta-app' FAKE_REGISTRY_DOWN=1 TRIVY_DB_DIR="$work/no-such-folder"
run_step tags
run_step scan
expect_fail "databases: no copy and no registry fail the step"

new_caller
export TARGETS=$'alpha\nbeta-app' TRIVY_DB_DIR="$work/no-such-folder"
run_step tags
run_step scan
expect_ok "databases: no copy gives a download"
expect_log "databases: no copy downloads the vulnerability database" "DOWNLOAD db"
expect_no_log "databases: no copy downloads no Java database before a scan needs it" "DOWNLOAD java-db"

new_caller
export TARGETS=$'alpha\nbeta-app' FAKE_REGISTRY_DOWN=1
db_copy db trivy.db "$valid"
db_copy java-db trivy-java.db "$old"
run_step tags
run_step scan
expect_ok "databases: an old copy of the Java database does not fail the step"
if [ -e "$caller/.image-check/trivy-caches/alpha/java-db" ]; then
  fail "databases: no target gets the old copy of the Java database"
else
  pass "databases: no target gets the old copy of the Java database"
fi

# The slow scan: the two targets of the fixture scan at the same time, each scan takes more than 5
# seconds and holds a lock in its host cache directory. A shared cache makes one scan fail on the
# lock; a per-target cache after one shared download lets both pass.
slow_state="$work/slow-state"
mkdir -p "$slow_state"
new_caller
export TARGETS=$'alpha\nbeta-app' REPORT_ONLY_TARGETS=alpha FAKE_TRIVY_SLOW=1
slow_step() {
  status=0
  (
    cd "$root" || exit 1
    STATE_DIR="$slow_state" BAKE_FILE="tests/fixtures/image/docker-bake.hcl" \
      TRIVY_IMAGE="ghcr.io/aquasecurity/trivy:0.0.0@sha256:0000000000000000000000000000000000000000000000000000000000000000" \
      "$script" "$1"
  ) >"$work/out" 2>&1 || status=$?
}
slow_step tags
slow_step scan
cp "$work/out" "$work/slow-scan.out"
expect_ok "slow scan: the scan step exits 0"
if grep -qF "cache may be in use" "$work/slow-scan.out"; then
  fail "slow scan: the step output holds no cache lock error"
else
  pass "slow scan: the step output holds no cache lock error"
fi
if [ "$(grep -cF -- '--download-db-only' "$FAKE_DOCKER_LOG")" = 1 ]; then
  pass "slow scan: one download of the database"
else
  fail "slow scan: one download of the database"
fi
alpha_cache="$(grep -F -- '--output /out/alpha.sarif' "$FAKE_DOCKER_LOG" | grep -oE -- '-v [^ ]+:/cache' | head -n 1 || true)"
beta_cache="$(grep -F -- '--output /out/beta-app.sarif' "$FAKE_DOCKER_LOG" | grep -oE -- '-v [^ ]+:/cache' | head -n 1 || true)"
if [ -n "$alpha_cache" ] && [ -n "$beta_cache" ] && [ "$alpha_cache" != "$beta_cache" ]; then
  pass "slow scan: the two scans mount different host cache directories at /cache"
else
  fail "slow scan: the two scans mount different host cache directories at /cache ($alpha_cache, $beta_cache)"
fi
if grep -F -- '--output /out/alpha.sarif' "$FAKE_DOCKER_LOG" | grep -qF -- 'TRIVY_CACHE_DIR=/cache' &&
  grep -F -- '--output /out/beta-app.sarif' "$FAKE_DOCKER_LOG" | grep -qF -- 'TRIVY_CACHE_DIR=/cache'; then
  pass "slow scan: each scan sets TRIVY_CACHE_DIR=/cache"
else
  fail "slow scan: each scan sets TRIVY_CACHE_DIR=/cache"
fi
for target in alpha beta-app; do
  if [ -f "$slow_state/trivy-caches/$target/db/trivy.db" ] &&
    [ -f "$slow_state/trivy-caches/$target/db/metadata.json" ]; then
    pass "slow scan: the cache of $target holds the database"
  else
    fail "slow scan: the cache of $target holds the database"
  fi
done
for target in alpha beta-app; do
  if [ "$(cat "$slow_state/status/$target" 2>/dev/null)" = 0 ]; then
    pass "slow scan: the status file of $target holds 0"
  else
    fail "slow scan: the status file of $target holds 0"
  fi
  id="$(jq -r '.runs[0].automationDetails.id' "$slow_state/sarif/$target.sarif" 2>/dev/null || true)"
  if [ "$id" = "trivy-image-$target/" ]; then
    pass "slow scan: SARIF id of $target"
  else
    fail "slow scan: SARIF id of $target is '$id'"
  fi
done
slow_step gate
expect_ok "slow scan: the gate exits 0"
if grep -q '^::error::' "$work/out"; then
  fail "slow scan: the gate reports no failed scan"
else
  pass "slow scan: the gate reports no failed scan"
fi

echo
echo "$cases cases, $failures failed"
[ "$failures" = 0 ]
