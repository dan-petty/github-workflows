#!/usr/bin/env bash
# The steps of the reusable workflow .github/workflows/trivy-db.yml, which keeps one copy of the Trivy
# databases in the GitHub Actions cache of a repository. A local run gives the same result, with
# Docker and jq on PATH:
#
#   KIND=db TRIVY_IMAGE=<image>@sha256:<digest> scripts/trivy-db.sh download
#
# The cache key of a copy ends with the time at which the copy gets old, NextUpdate of its
# metadata.json, as <year><month><day>T<hour><minute>Z in UTC. So the step need reads the key and
# downloads no copy.
#
# Steps:
#   need      Prints needed=true when MATCHED_KEY is empty, holds no time, or names a time that is less
#             than MIN_HOURS away, and needed=false for each other key.
#   download  Trivy (the image TRIVY_IMAGE, run with docker) downloads the database KIND into
#             DB_DIR/KIND. The step prints copy=<prefix><time>, the cache key of the copy. It fails when
#             Trivy gets no database.
#   prune     Deletes each cache of REF whose key starts with the prefix of KIND, except the newest KEEP.
#             A cache that it cannot delete gives a warning: GitHub deletes a cache that no job reads
#             for 7 days.
#
# Inputs (environment variables):
#   KIND         db, the vulnerability database, or java-db, the index of the Java archives.
#   MATCHED_KEY  need: the key of the newest copy. Empty: the cache holds no copy.
#   MIN_HOURS    need: the hours that a copy must stay valid. Default: 13.
#   DB_DIR       download: the folder of the copies. Default: ~/.cache/trivy-daily
#   TRIVY_IMAGE  download: the Trivy image reference, with a digest.
#   REPOSITORY   prune: the repository, <owner>/<name>.
#   REF          prune: the ref of the caches, such as refs/heads/main.
#   KEEP         prune: the number of copies that stay. Default: 2, because a job can still read the
#                older copy.
set -euo pipefail

die() {
  echo "trivy-db: $1" >&2
  exit 1
}

case "${KIND-}" in
  db) prefix=trivy-db- download=--download-db-only ;;
  java-db) prefix=trivy-java-db- download=--download-java-db-only ;;
  *) die "KIND '${KIND-}' is not db or java-db" ;;
esac

step_need() {
  local time until now min_hours="${MIN_HOURS:-13}" needed=true
  [[ "$min_hours" =~ ^[0-9]+$ ]] || die "MIN_HOURS '$min_hours' is not a number"
  time="${MATCHED_KEY-}"
  time="${time#"$prefix"}"
  if [[ "$time" =~ ^([0-9]{4})([0-9]{2})([0-9]{2})T([0-9]{2})([0-9]{2})Z$ ]] &&
    until="$(date -u -d "${BASH_REMATCH[1]}-${BASH_REMATCH[2]}-${BASH_REMATCH[3]} ${BASH_REMATCH[4]}:${BASH_REMATCH[5]}" +%s 2>/dev/null)"; then
    now="$(date -u +%s)"
    if [ "$((until - now))" -ge "$((min_hours * 3600))" ]; then
      needed=false
    fi
    echo "trivy-db: the copy of $KIND is valid until $(date -u -d "@$until" '+%Y-%m-%d %H:%M UTC')" >&2
  else
    echo "trivy-db: the cache holds no copy of $KIND" >&2
  fi
  printf 'needed=%s\n' "$needed"
}

step_download() {
  local db_dir="${DB_DIR:-$HOME/.cache/trivy-daily}" next
  [ -n "${TRIVY_IMAGE-}" ] || die "TRIVY_IMAGE is empty"
  mkdir -p "$db_dir"
  # An empty folder, so Trivy has no older copy that it can keep.
  rm -rf "${db_dir:?}/$KIND"
  docker run --rm --user "$(id -u):$(id -g)" -v "$db_dir:/cache" -e TRIVY_CACHE_DIR=/cache \
    -e TRIVY_DISABLE_TELEMETRY=true -e HOME=/tmp \
    "$TRIVY_IMAGE" image --config /dev/null --no-progress "$download" >&2
  next="$(jq -er '.NextUpdate' "$db_dir/$KIND/metadata.json")" || die "the copy of $KIND holds no NextUpdate"
  printf 'copy=%s%s\n' "$prefix" "$(date -u -d "$next" +%Y%m%dT%H%MZ)"
}

step_prune() {
  local id keep="${KEEP:-2}"
  [[ "$keep" =~ ^[1-9][0-9]*$ ]] || die "KEEP '$keep' is not a number above 0"
  [ -n "${REPOSITORY-}" ] || die "REPOSITORY is empty"
  [ -n "${REF-}" ] || die "REF is empty"
  gh api --method GET "repos/$REPOSITORY/actions/caches" \
    -f key="$prefix" -f ref="$REF" -f sort=created_at -f direction=desc -f per_page=100 \
    --jq '.actions_caches[].id' | tail -n "+$((keep + 1))" | while IFS= read -r id; do
    if gh api --silent --method DELETE "repos/$REPOSITORY/actions/caches/$id"; then
      echo "trivy-db: deleted the older copy $id of $KIND"
    else
      echo "::warning::trivy-db: the older copy $id of $KIND stays in the cache"
    fi
  done
}

[ "$#" -gt 0 ] || die "give a step: need, download or prune"
for step in "$@"; do
  case "$step" in
    need) step_need ;;
    download) step_download ;;
    prune) step_prune ;;
    *) die "unknown step '$step'" ;;
  esac
done
