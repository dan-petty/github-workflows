#!/usr/bin/env bash
# The check of scripts/trivy-db.sh, with no Docker daemon and no network. The test puts a fake docker and
# a fake gh on PATH: the docker writes a database with the NextUpdate of the case, and the gh answers the
# list of the caches from a variable and logs each request that deletes. It needs jq. Run it from the
# repository root: `tests/test-trivy-db.sh`.
set -euo pipefail

script="$PWD/scripts/trivy-db.sh"
work=$(mktemp -d)
trap 'rm -rf "${work:?}"' EXIT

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

mkdir -p "$work/bin"
cat >"$work/bin/docker" <<'EOF_DOCKER'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_LOG"
if [ "${FAKE_REGISTRY_DOWN-}" = 1 ]; then exit 1; fi
for arg in "$@"; do
  case "$arg" in
    *:/cache) cache="${arg%:/cache}" ;;
    --download-db-only) kind=db ;;
    --download-java-db-only) kind=java-db ;;
  esac
done
if [ -e "$cache/$kind" ]; then
  echo "an older copy is in the folder" >&2
  exit 1
fi
mkdir -p "$cache/$kind"
printf '%s\n' "$FAKE_METADATA" >"$cache/$kind/metadata.json"
echo "a line of Trivy on the standard output"
EOF_DOCKER
cat >"$work/bin/gh" <<'EOF_GH'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_LOG"
case " $* " in
  *" --method DELETE "*) [ "${FAKE_DELETE_REFUSED-}" != 1 ] ;;
  *) tr ' ' '\n' <<<"${FAKE_CACHES-}" | sed '/^$/d' ;;
esac
EOF_GH
chmod +x "$work/bin/docker" "$work/bin/gh"
export PATH="$work/bin:$PATH" FAKE_LOG="$work/log"
: >"$FAKE_LOG"

key() { # PREFIX HOURS
  printf '%s%s' "$1" "$(date -u -d "$2 hours" +%Y%m%dT%H%MZ)"
}
need() { # KIND KEY [MIN_HOURS]
  KIND="$1" MATCHED_KEY="$2" MIN_HOURS="${3:-13}" "$script" need 2>/dev/null
}
status() { # COMMAND...
  if "$@" >/dev/null 2>&1; then echo 0; else echo 1; fi
}

check "need: no copy" "needed=true" "$(need db "")"
check "need: a copy with 20 hours left" "needed=false" "$(need db "$(key trivy-db- 20)")"
check "need: a copy with 12 hours left" "needed=true" "$(need db "$(key trivy-db- 12)")"
check "need: an old copy" "needed=true" "$(need db "$(key trivy-db- -3)")"
check "need: the limit is an input" "needed=false" "$(need db "$(key trivy-db- 12)" 7)"
check "need: a Java copy" "needed=false" "$(need java-db "$(key trivy-java-db- 60)")"
check "need: a key with no time" "needed=true" "$(need db trivy-db-2026-01-02)"
check "need: a key with a wrong date" "needed=true" "$(need db trivy-db-99999999T9999Z)"
check "need: the key of the other database" "needed=true" "$(need db "$(key trivy-java-db- 60)")"

export TRIVY_IMAGE="example.com/trivy:0.0.0@sha256:0000" DB_DIR="$work/copies"
export FAKE_METADATA='{"Version":2,"NextUpdate":"2030-01-02T03:04:05.678061454Z"}'
check "download: the output holds the name of the copy only" "copy=trivy-db-20300102T0304Z" \
  "$(KIND=db "$script" download 2>/dev/null)"
check "download: a new copy takes the place of the older one" "copy=trivy-db-20300102T0304Z" \
  "$(KIND=db "$script" download 2>/dev/null)"
check "download: the Java database" "copy=trivy-java-db-20300102T0304Z" \
  "$(KIND=java-db "$script" download 2>/dev/null)"
check "download: no root config" 3 "$(grep -cF -- "image --config /dev/null" "$FAKE_LOG")"
check "download: need reads the key" "needed=false" "$(need db trivy-db-29990102T0304Z)"
check "download: no registry fails" 1 "$(KIND=db FAKE_REGISTRY_DOWN=1 status "$script" download)"
check "download: no NextUpdate fails" 1 "$(KIND=db FAKE_METADATA='{}' status "$script" download)"
check "download: no image fails" 1 "$(KIND=db TRIVY_IMAGE='' status "$script" download)"
check "a wrong KIND fails" 1 "$(KIND=other status "$script" need)"
check "a wrong MIN_HOURS fails" 1 "$(KIND=db MIN_HOURS=x status "$script" need)"

export REPOSITORY=example/app REF=refs/heads/main
deleted() { sed -n 's|.*DELETE .*/caches/||p' "$FAKE_LOG" | tr '\n' ' '; }
: >"$FAKE_LOG"
FAKE_CACHES="14 13 12 11" KIND=db "$script" prune >/dev/null
check "prune: the two newest copies stay" "12 11 " "$(deleted)"
check "prune: only the copies of the database and of the ref" 1 \
  "$(grep -cF -- "repos/example/app/actions/caches -f key=trivy-db- -f ref=refs/heads/main " "$FAKE_LOG")"
: >"$FAKE_LOG"
FAKE_CACHES="14 13" KIND=db "$script" prune >/dev/null
check "prune: two copies stay" "" "$(deleted)"
FAKE_CACHES="" KIND=db "$script" prune >/dev/null
check "prune: no copy" "" "$(deleted)"
check "prune: a refused request gives a warning and no failure" \
  "::warning::trivy-db: the older copy 11 of db stays in the cache" \
  "$(FAKE_CACHES="13 12 11" FAKE_DELETE_REFUSED=1 KIND=db "$script" prune)"
check "prune: KEEP=0 fails" 1 "$(KIND=db KEEP=0 status "$script" prune)"

if [ "$failures" -gt 0 ]; then
  echo "$failures checks failed" >&2
  exit 1
fi
