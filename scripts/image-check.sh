#!/usr/bin/env bash
# The steps of the reusable workflow .github/workflows/image.yml. The workflow builds the targets of a
# bake file of the caller with docker/bake-action. It runs the step driver before that build and each
# other step after it, from the root of the caller repository. A local run gives the same result,
# with Docker and jq on PATH and the images built and loaded:
#
#   TARGETS=app BAKE_FILE=docker-bake.hcl TRIVY_IMAGE=<image>@sha256:<digest> scripts/image-check.sh tags scan gate
#
# Steps:
#   driver         Prints driver=<name>, the Buildx driver of the build. docker when docker info shows the
#                  containerd image store: the builder of the engine then reads the registry cache of the
#                  bake file and loads each image with no tar copy. docker-container for the other image
#                  store, whose builder cannot read that cache.
#   tags           docker buildx bake --print of TARGETS: the tag of each target, in STATE_DIR/tags.
#   smoke-build    The stage <target>-smoke of SMOKE_DOCKERFILE for each target, with the build argument
#                  <TARGET>_IMAGE set to the tag. <TARGET> is the target name in upper case, with _ in
#                  place of -. Empty SMOKE_DOCKERFILE does no work.
#   smoke-command  SMOKE_COMMAND once for each target, with TARGET and IMAGE_REF in its environment.
#                  Empty SMOKE_COMMAND does no work.
#   scan           Trivy (the image TRIVY_IMAGE, run with docker) on each image, all at the same time. The
#                  step moves the copies of the databases in TRIVY_DB_DIR to STATE_DIR/trivy-cache. Trivy
#                  uses a copy that is still valid, and downloads a new one when the copy is old or
#                  missing. The step fails when it gets no valid database, so an old copy never decides a
#                  scan. The step links the databases into one cache directory per target at
#                  STATE_DIR/trivy-caches/<target>, and mounts
#                  that cache at /cache with TRIVY_CACHE_DIR=/cache, so parallel scans take no shared
#                  cache lock. Each Trivy image invocation passes --config /dev/null, so a trivy.yaml
#                  of the caller cannot change the scan. Each target scan passes --scanners vuln and
#                  --ignore-unfixed. The first scan of a target reports the HIGH and CRITICAL findings
#                  with --exit-code 0: it writes one SARIF file, STATE_DIR/sarif/<target>.sarif, with
#                  the id trivy-image-<target>/ in runs[].automationDetails. A target with a finding,
#                  or with a first scan that did not finish, gets a scan with --format table and no
#                  output file, so the job log shows the findings. A target that is not in
#                  REPORT_ONLY_TARGETS is a gate target: a last scan with --severity GATE_SEVERITY
#                  and --exit-code 1 decides its gate. STATE_DIR/status/<target> gets the exit code
#                  of the gate scan, or of the first scan when that one did not finish. The step
#                  fails only when it cannot scan: the step gate reports the scans.
#   gate           Fails when a scan has a nonzero exit code or no result. It runs after the upload of
#                  the SARIF files, so a failed gate scan still reaches code scanning.
#
# Inputs (environment variables):
#   TARGETS              the bake targets, separated by new lines, spaces or commas.
#   BAKE_FILE            the bake file of the caller, relative to the current folder.
#   SMOKE_DOCKERFILE     the Dockerfile of the smoke stages. Empty gives no smoke build.
#   SMOKE_COMMAND        the smoke command. Empty gives no smoke command.
#   REPORT_ONLY_TARGETS  the targets that Trivy scans with the exit code 0, separated as TARGETS.
#   GATE_SEVERITY        the severities that fail a gate target: HIGH,CRITICAL (default) or CRITICAL.
#   TRIVY_IMAGE          the Trivy image reference, with a digest.
#   TRIVY_IGNORE_FILE    the Trivy ignore file, used when it exists. Default: .trivyignore.yaml
#   TRIVY_DB_DIR         the folder of the copies of the databases, db and java-db, that
#                        .github/workflows/trivy-db.yml keeps. Empty or no such folder: no copy.
#   STATE_DIR            the folder of the files of the steps. Default: .image-check
set -euo pipefail

state_dir="${STATE_DIR:-.image-check}"
tags_file="$state_dir/tags"
trivy_ignore_file="${TRIVY_IGNORE_FILE:-.trivyignore.yaml}"

die() {
  echo "image-check: $1" >&2
  exit 1
}

# words TEXT: each word of TEXT, one on each line. A new line, a space and a comma separate words.
words() {
  local text="${1//,/ }" word
  local -a list
  read -r -d '' -a list <<<"$text" || true
  for word in ${list[@]+"${list[@]}"}; do
    printf '%s\n' "$word"
  done
}

# targets: the target names of TARGETS, checked. A name is a file name and the start of a variable
# name, so it holds letters, digits, - and _ only.
targets() {
  local target found=0
  while IFS= read -r target; do
    found=1
    [[ "$target" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "the target name '$target' holds a character other than a letter, a digit, - and _"
    printf '%s\n' "$target"
  done < <(words "${TARGETS-}")
  [ "$found" = 1 ] || die "TARGETS names no target"
}

# tagged: the tags file, one "target<TAB>tag" line for each target.
tagged() {
  [ -f "$tags_file" ] || die "$tags_file is missing: run the step tags first"
  cat "$tags_file"
}

# image_var TARGET: the build argument of the smoke stage, <TARGET>_IMAGE.
image_var() {
  local name="${1^^}"
  printf '%s_IMAGE\n' "${name//-/_}"
}

step_driver() {
  local store driver=docker-container
  store="$(docker info --format '{{json .DriverStatus}}')"
  if [[ "$store" == *io.containerd.snapshotter.* ]]; then
    driver=docker
  fi
  echo "image-check: the image store of the Docker Engine selects the Buildx driver $driver" >&2
  printf 'driver=%s\n' "$driver"
}

step_tags() {
  local -a names
  local target json tag list
  # The assignment fails the step when a name is wrong, which a process substitution does not.
  list="$(targets)"
  mapfile -t names <<<"$list"
  [ -n "${BAKE_FILE-}" ] || die "BAKE_FILE is empty"
  json="$(docker buildx bake --file "$BAKE_FILE" --print "${names[@]}")"
  mkdir -p "$state_dir"
  : >"$tags_file"
  for target in "${names[@]}"; do
    tag="$(jq -er --arg target "$target" '.target[$target].tags[0]' <<<"$json")" ||
      die "the target '$target' has no tag in $BAKE_FILE"
    printf '%s\t%s\n' "$target" "$tag" >>"$tags_file"
  done
}

step_smoke_build() {
  local target tag
  if [ -z "${SMOKE_DOCKERFILE-}" ]; then
    echo "image-check: no smoke Dockerfile, no smoke build"
    return 0
  fi
  while IFS=$'\t' read -r target tag; do
    echo "image-check: smoke stage $target-smoke of $SMOKE_DOCKERFILE"
    # The builder default reads the image that the bake step loaded into the local image store. A
    # docker-container builder of docker/setup-buildx-action cannot read it.
    docker buildx build --builder default --progress plain --file "$SMOKE_DOCKERFILE" \
      --target "$target-smoke" --build-arg "$(image_var "$target")=$tag" .
  done < <(tagged)
}

step_smoke_command() {
  local target tag
  if [ -z "${SMOKE_COMMAND-}" ]; then
    echo "image-check: no smoke command"
    return 0
  fi
  while IFS=$'\t' read -r target tag; do
    echo "image-check: smoke command for $target"
    TARGET="$target" IMAGE_REF="$tag" bash -c "$SMOKE_COMMAND"
  done < <(tagged)
}

# trivy CACHE_DIR ARGS...: Trivy in a container, as the user of the runner, with the host directory
# CACHE_DIR mounted at /cache. The container reads the local image through the Docker socket, so it
# gets the group of the socket.
trivy() {
  local cache_dir="$1" socket="${DOCKER_SOCKET:-/var/run/docker.sock}" group
  shift
  group="$(stat -c %g "$socket" 2>/dev/null || echo 0)"
  docker run --rm --user "$(id -u):$(id -g)" --group-add "$group" \
    -v "$socket:/var/run/docker.sock" -v "$PWD:/work:ro" -w /work \
    -v "$state_dir/sarif:/out" -v "$cache_dir:/cache" -e TRIVY_CACHE_DIR=/cache \
    -e TRIVY_DISABLE_TELEMETRY=true -e HOME=/tmp \
    "$TRIVY_IMAGE" "$@"
}

# scan_one TARGET TAG: scan one image and write its status file. The step never fails here.
scan_one() {
  local target="$1" tag="$2" code=0 exit_code=1
  local cache_dir="$state_dir/trivy-caches/$target"
  local gate_severity="${GATE_SEVERITY:-HIGH,CRITICAL}"
  local -a scan=(image --skip-db-update --image-src docker --config /dev/null --scanners vuln \
    --ignore-unfixed)
  local -a report=(--severity 'HIGH,CRITICAL' --exit-code 0)
  if printf '%s\n' "$report_only" | grep -qxF -- "$target"; then
    exit_code=0
  fi
  if [ -f "$trivy_ignore_file" ]; then
    scan+=(--ignorefile "/work/$trivy_ignore_file")
  fi
  echo "image-check: scan $target with --exit-code $exit_code for $gate_severity"
  # A finding does not change the exit code of this scan, so a nonzero code means it did not finish.
  trivy "$cache_dir" "${scan[@]}" "${report[@]}" --format sarif --output "/out/$target.sarif" "$tag" || code=$?
  if [ -s "$state_dir/sarif/$target.sarif" ]; then
    jq --arg id "trivy-image-$target/" '.runs[] |= (.automationDetails.id = $id)' \
      "$state_dir/sarif/$target.sarif" >"$state_dir/sarif/$target.sarif.tmp"
    mv "$state_dir/sarif/$target.sarif.tmp" "$state_dir/sarif/$target.sarif"
  fi
  # The table reaches the job log. Its exit code does not change the gate or the SARIF file.
  if [ "$code" != 0 ] || jq -e '[.runs[].results[]] | length > 0' "$state_dir/sarif/$target.sarif" >/dev/null; then
    trivy "$cache_dir" "${scan[@]}" "${report[@]}" --format table "$tag" || true
  fi
  if [ "$exit_code" = 1 ] && [ "$code" = 0 ]; then
    trivy "$cache_dir" "${scan[@]}" --severity "$gate_severity" --exit-code 1 --format table \
      --output /dev/null "$tag" || code=$?
  fi
  echo "$code" >"$state_dir/status/$target"
}

# databases: a valid vulnerability database in STATE_DIR/trivy-cache, one time for all targets. Trivy
# reads NextUpdate of the copy: it makes no request for a valid copy, and it exits 1 when the copy is
# old or missing and no registry answers.
databases() {
  local cache_dir="$state_dir/trivy-cache" kind
  for kind in db java-db; do
    if [ -n "${TRIVY_DB_DIR-}" ] && [ -f "$TRIVY_DB_DIR/$kind/metadata.json" ]; then
      mv "$TRIVY_DB_DIR/$kind" "$cache_dir/"
    fi
  done
  trivy "$cache_dir" image --config /dev/null --download-db-only
  # Only a target with a Java archive reads the other database, and its scan downloads it then. So
  # the step refreshes an old copy for all targets, and a failed download only removes that copy.
  if [ -d "$cache_dir/java-db" ] &&
    ! trivy "$cache_dir" image --config /dev/null --download-java-db-only; then
    echo "image-check: the copy of the Java database is old, and the scan that needs it downloads its own" >&2
    rm -rf "$cache_dir/java-db"
  fi
  for kind in db java-db; do
    if [ -f "$cache_dir/$kind/metadata.json" ]; then
      echo "image-check: the database $kind: $(cat "$cache_dir/$kind/metadata.json")"
    fi
  done
}

step_scan() {
  local target tag kind
  local -a pids=()
  [ -n "${TRIVY_IMAGE-}" ] || die "TRIVY_IMAGE is empty"
  # The SARIF file and the table hold HIGH and CRITICAL findings, so the gate reads no other severity.
  case "${GATE_SEVERITY:-HIGH,CRITICAL}" in
    HIGH,CRITICAL | CRITICAL) ;;
    *) die "GATE_SEVERITY '$GATE_SEVERITY' is not HIGH,CRITICAL or CRITICAL" ;;
  esac
  report_only="$(words "${REPORT_ONLY_TARGETS-}")"
  rm -rf "$state_dir/sarif" "$state_dir/status" "$state_dir/trivy-cache" "$state_dir/trivy-caches"
  mkdir -p "$state_dir/sarif" "$state_dir/status" "$state_dir/trivy-cache"
  databases
  while IFS=$'\t' read -r target tag; do
    mkdir -p "$state_dir/trivy-caches/$target"
    # A link takes no disk space. A scan only reads the file, and an update of Trivy writes a new file.
    for kind in db java-db; do
      if [ -d "$state_dir/trivy-cache/$kind" ]; then
        cp -Rl "$state_dir/trivy-cache/$kind" "$state_dir/trivy-caches/$target/"
      fi
    done
    scan_one "$target" "$tag" &
    pids+=("$!")
  done < <(tagged)
  wait "${pids[@]}"
}

step_gate() {
  local target tag code failed=0
  while IFS=$'\t' read -r target tag; do
    if [ ! -f "$state_dir/status/$target" ]; then
      echo "::error::image-check: the scan of $target has no result" >&2
      failed=1
      continue
    fi
    code="$(cat "$state_dir/status/$target")"
    if [ "$code" != 0 ]; then
      echo "::error::image-check: the scan of $target ($tag) failed with the exit code $code" >&2
      failed=1
    fi
  done < <(tagged)
  return "$failed"
}

[ "$#" -gt 0 ] || die "give a step: driver, tags, smoke-build, smoke-command, scan or gate"
report_only=""
for step in "$@"; do
  case "$step" in
    driver) step_driver ;;
    tags) step_tags ;;
    smoke-build) step_smoke_build ;;
    smoke-command) step_smoke_command ;;
    scan) step_scan ;;
    gate) step_gate ;;
    *) die "unknown step '$step'" ;;
  esac
done
