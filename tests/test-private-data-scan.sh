#!/usr/bin/env bash
# Tests of the private-data guard: scripts/private-data-scan.sh with the rules of .gitleaks.toml.
# Each case writes one temporary file and checks the exit code of `gitleaks dir` on it: 1 when the
# guard must refuse the file, 0 when it must admit it. A case of source code writes a .py file, which
# the rule local-network-name-code scans. The cases of a caller config run in a folder that looks as
# the checkout of a caller of private-data.yml: the config of the caller, and the shared rules in
# .workflow-source. The cases build each private value at run time, so this file holds no value that
# the guard refuses. The cases of a range run `gitleaks git --log-opts=<base>..<head>` in a git
# repository, as the job of a pull request does. Run it with `tests/test-private-data-scan.sh`.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
scan="$root/scripts/private-data-scan.sh"
unset GITLEAKS_CONFIG
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0
cases=0

# ip A B C D writes the IPv4 address A.B.C.D.
ip() {
  local IFS=.
  echo "$*"
}
dev=dev
lan=lan
local_tld=local
upper_local=LOCAL

# expect WANT NAME CONTENT [DOMAINS] [FILE]: scan the file FILE of a folder that holds CONTENT, with
# PRIVATE_DOMAINS set to DOMAINS, and compare the exit code with WANT. FILE is file.txt when the call
# names none.
expect() {
  local want="$1" name="$2" content="$3" domains="${4-}" file="${5:-file.txt}" got=0
  local dir="$work/$name"
  cases=$((cases + 1))
  mkdir -p "$dir"
  printf '%s\n' "$content" >"$dir/$file"
  PRIVATE_DOMAINS="$domains" GITHUB_ACTIONS='' "$scan" dir "$dir" >"$dir.log" 2>&1 || got=$?
  if [ "$got" -eq "$want" ]; then
    echo "ok   $name"
  else
    echo "FAIL $name: exit $got, want $want"
    sed 's/^/     /' "$dir.log"
    failures=$((failures + 1))
  fi
}

# caller_file NAME PATH CONTENT: write the file PATH of the caller folder NAME. A new folder gets
# the shared rules in .workflow-source, where the job of private-data.yml checks them out.
caller_file() {
  local dir="$work/$1"
  if [ ! -d "$dir/.workflow-source" ]; then
    mkdir -p "$dir/.workflow-source"
    cp "$root/.gitleaks.toml" "$dir/.workflow-source/"
  fi
  mkdir -p "$(dirname "$dir/$2")"
  printf '%s\n' "$3" >"$dir/$2"
}

# expect_caller WANT NAME CONFIG [DOMAINS]: scan the caller folder NAME from its root, as the job
# of private-data.yml does, with GITLEAKS_CONFIG set to CONFIG, and compare the exit code with WANT.
expect_caller() {
  local want="$1" name="$2" config="$3" domains="${4-}" got=0
  cases=$((cases + 1))
  (cd "$work/$name" &&
    GITLEAKS_CONFIG="$config" PRIVATE_DOMAINS="$domains" GITHUB_ACTIONS='' "$scan" dir .) \
    >"$work/$name.log" 2>&1 || got=$?
  if [ "$got" -eq "$want" ]; then
    echo "ok   $name"
  else
    echo "FAIL $name: exit $got, want $want"
    sed 's/^/     /' "$work/$name.log"
    failures=$((failures + 1))
  fi
}

# expect_log NAME TEXT: the log of case NAME holds TEXT.
expect_log() {
  cases=$((cases + 1))
  if grep -qF -- "$2" "$work/$1.log"; then
    echo "ok   $1 log"
  else
    echo "FAIL $1 log: no line holds: $2"
    failures=$((failures + 1))
  fi
}

# The cases of the acceptance criteria of dan-petty/infra#4.
expect 1 issue-host "address: $(ip 10 0 0 1)
host: node1.$lan"
expect 0 k3s-cluster-cidr "cluster-cidr: $(ip 10 42 0 0)/16"

# RFC 1918, CGNAT and link-local host addresses and subnets.
expect 1 rfc1918-10 "server: $(ip 10 1 2 3)"
expect 1 rfc1918-172 "server: $(ip 172 16 5 4)"
expect 1 rfc1918-172-top "server: $(ip 172 31 255 1)"
expect 1 rfc1918-192 "server: http://$(ip 192 168 1 10):8080/"
expect 1 rfc1918-subnet "subnet: $(ip 192 168 1 0)/24"
expect 1 cgnat "server: $(ip 100 64 0 1)"
expect 1 cgnat-top "server: $(ip 100 127 255 254)"
expect 1 link-local-ipv4 "server: $(ip 169 254 1 1)"
expect 1 cloud-imds-other "server: $(ip 169 254 169 253)"
expect 1 link-local-ipv6 "server: fe$((80))::1"
expect 1 k3s-pod-address "pod: $(ip 10 42 3 17)"
expect 1 podman-bridge-host "container: $(ip 10 88 0 5)"
expect 1 aks-overlay-pod-host "pod: $(ip 10 244 1 10)"

# Public addresses, the RFC 5737 ranges, the cluster/container defaults, cloud IMDS and the block of each range.
expect 0 public-172 "server: $(ip 172 15 0 1) and $(ip 172 32 0 1)"
expect 0 public-100 "server: $(ip 100 128 0 1)"
expect 0 version-string "version: 1.$(ip 10 0 0 1)"
expect 0 rfc5737 "servers: $(ip 192 0 2 10), $(ip 198 51 100 7) and $(ip 203 0 113 0)/24"
expect 0 k3s-service-cidr "service-cidr: $(ip 10 43 0 0)/16"
expect 0 podman-bridge-cidr "subnet: $(ip 10 88 0 0)/16"
expect 0 aks-overlay-pod-cidr "pod-cidr: $(ip 10 244 0 0)/16"
expect 0 cloud-imds-cidr "except: [$(ip 169 254 169 254)/32]"
expect 0 cloud-imds-host "url: http://$(ip 169 254 169 254)/latest/meta-data/"
expect 0 rfc-blocks "except: [$(ip 10 0 0 0)/8, $(ip 172 16 0 0)/12, $(ip 192 168 0 0)/16, $(ip 100 64 0 0)/10, $(ip 169 254 0 0)/16]"

# Names of a local network.
expect 1 lan-name "host: printer.$lan"
expect 1 local-name "host: nas.$local_tld."
expect 0 cluster-local "url: http://web.default.svc.cluster.$local_tld:8080"
expect 0 local-file-name "file: mise.$local_tld.toml"

# Source code: the rule local-network-name-code refuses a host name of a local network after a quote,
# // or @, and the rule local-network-name skips the file, so an attribute of the same form passes.
expect 1 code-local-in-string "host = \"nas.$local_tld\"" "" code.py
expect 1 code-lan-in-url "url = \"http://printer.$lan:8080/\"" "" code.py
expect 1 code-local-in-address "mail = \"admin@nas.$local_tld\"" "" code.py
expect 1 code-local-upper "host = \"NAS.$upper_local\"" "" code.py
expect 0 code-local-call "threading.$local_tld()" "" code.py
expect 0 code-local-attribute "self.$local_tld / path" "" code.py
expect 0 code-local-key "pins.$local_tld:" "" code.py
expect 0 code-local-version "version.$local_tld" "" code.py
expect 0 code-local-enum "TrialReason.$upper_local" "" code.py
expect 0 code-cluster-local "url = \"http://web.default.svc.cluster.$local_tld:8080\"" "" code.py
expect 0 code-comment "# printer.$lan" "" code.py
expect_log code-local-in-string "local-network-name-code"

# Device paths.
expect 1 block-device "device: /$dev/sda"
expect 1 disk-by-id "device: /$dev/disk/by-id/nvme-EXAMPLE_SERIAL"
expect 0 pseudo-devices "out: /$dev/null /$dev/stdout /$dev/stderr /$dev/urandom /$dev/fd/3 /$dev/shm."
expect 0 pseudo-device-fuse "device: /$dev/fuse"
expect 1 fuse-prefix-device "device: /$dev/fuse0"
expect 0 termination-log "terminationMessagePath: /$dev/termination-log"
expect 0 not-a-device "path: /var/$dev/sda and https://example.com/$dev/sda"
# Bash socket paths: a redirection, a command string and a document hold one, and the rule device-path
# admits the bare name and the host and port form. A further part after the port, and a device name
# that only starts with a socket name, still fail.
expect 0 tcp-socket-redirect "exec 3<>/$dev/tcp/example.com/80"
expect 0 udp-socket-rfc5737 "exec 3<>/$dev/udp/$(ip 192 0 2 53)/53"
expect 0 tcp-socket-bash-c "bash -c '</$dev/tcp/localhost/5432'"
expect 0 tcp-socket-bare-text "bash /$dev/tcp"
expect 1 tcp-socket-private-address "exec 3<>/$dev/tcp/$(ip 192 168 1 10)/80"
expect 1 tcp-socket-local-name "exec 3<>/$dev/tcp/printer.$local_tld/80"
expect 1 tcp-socket-extra-part "exec 3<>/$dev/tcp/example.com/80/extra"
expect 1 tcp-prefix-device "device: /$dev/tcp0"

# The rule private-domain, which the guard makes from PRIVATE_DOMAINS.
domains="example.net
EXAMPLE.org "
expect 1 private-domain "url: https://www.example.net/path" "$domains"
expect_log private-domain "The rule private-domain refuses the 2 domains of PRIVATE_DOMAINS."
expect 1 private-domain-upper "mail: admin@EXAMPLE.ORG" "$domains"
expect 0 public-domain "url: https://example.com and https://notexample.net and example.network" "$domains"
expect 0 no-private-domains "url: https://www.example.net/path"
expect_log no-private-domains "PRIVATE_DOMAINS is not set, so the rule private-domain did not run."
expect 2 bad-private-domains "url: https://example.com" "example.net
not a domain"
expect_log bad-private-domains "Line 2 of PRIVATE_DOMAINS is not a domain name."

# A config of a caller extends the shared rules: it adds its own rules and allowlists, and the
# shared rules and the rule private-domain stay. The job checks out the shared rules into
# .workflow-source, which the scan skips.
extends='[extend]
path = ".workflow-source/.gitleaks.toml"
'
caller_rules="$extends"'
[[allowlists]]
targetRules = ["private-ipv4"]
paths = ["^vendor/"]

[[rules]]
id = "ticket"
description = "A ticket number of the caller"
regex = "TICKET-[0-9]{6}"'
ticket="TICKET-$((100000 + 23456))"

caller_file caller-allowlist rules.toml "$caller_rules"
caller_file caller-allowlist vendor/file.txt "server: $(ip 10 1 2 3)"
expect_caller 0 caller-allowlist rules.toml
caller_file caller-shared-rule rules.toml "$caller_rules"
caller_file caller-shared-rule src/file.txt "server: $(ip 10 1 2 3)"
expect_caller 1 caller-shared-rule rules.toml
caller_file caller-own-rule rules.toml "$caller_rules"
caller_file caller-own-rule file.txt "see $ticket"
expect_caller 1 caller-own-rule rules.toml
expect 0 no-caller-rule "see $ticket"
caller_file caller-secret rules.toml "$caller_rules"
caller_file caller-secret file.txt "token: ghp_$(printf 'a1B2c3D4e5F6%.0s' 1 2 3)"
expect_caller 1 caller-secret rules.toml
caller_file caller-domain rules.toml "$caller_rules"
caller_file caller-domain file.txt "url: https://www.example.net/path"
expect_caller 1 caller-domain rules.toml "example.net"
expect_log caller-domain "private-domain"
caller_file caller-source-folder rules.toml "$extends"
caller_file caller-source-folder .workflow-source/file.txt "server: $(ip 10 1 2 3)"
expect_caller 0 caller-source-folder rules.toml
caller_file no-config-source-folder .workflow-source/file.txt "server: $(ip 10 1 2 3)"
expect_caller 0 no-config-source-folder ""
caller_file caller-no-extend rules.toml '[extend]
useDefault = true'
caller_file caller-no-extend file.txt "url: https://example.com"
expect_caller 2 caller-no-extend rules.toml
expect_log caller-no-extend "rules.toml does not give the rule private-ipv4."
caller_file caller-missing-config file.txt "url: https://example.com"
expect_caller 2 caller-missing-config rules.toml
expect_log caller-missing-config "GITLEAKS_CONFIG names no file: rules.toml"

# The data folder of devops-cli: a command of devops-cli run in a checkout writes .data/ at its root,
# and gitleaks reads the file of a folder that .gitignore lists. The guard skips .data/ at the root
# and scans the same value in each other folder.
caller_file data-folder .data/cache/llm/example.json "server: $(ip 10 1 2 3)"
caller_file data-folder .data/roadmap/example.json "token: ghp_$(printf 'a1B2c3D4e5F6%.0s' 1 2 3)"
expect_caller 0 data-folder ""
caller_file data-folder-control cache/llm/example.json "server: $(ip 10 1 2 3)"
expect_caller 1 data-folder-control ""
caller_file data-folder-nested src/.data/example.json "server: $(ip 10 1 2 3)"
expect_caller 1 data-folder-nested ""

# The scan of a pull request (#70): the job runs `git --log-opts=<base>..<head>`, which scans each
# commit of the range, also one whose value a later commit removes. The hook with --staged reads the
# staged changes only, so it finds nothing in such a run.
range_git() {
  git -C "$work/range" -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false \
    -c core.hooksPath=/dev/null "$@"
}
# expect_range WANT NAME ARGUMENT...: run the guard in the repository of the range cases with the
# arguments of `gitleaks git`, and compare the exit code with WANT.
expect_range() {
  local want="$1" name="$2" got=0
  shift 2
  cases=$((cases + 1))
  (cd "$work/range" && GITHUB_ACTIONS='' "$scan" git "$@") >"$work/$name.log" 2>&1 || got=$?
  if [ "$got" -eq "$want" ]; then
    echo "ok   $name"
  else
    echo "FAIL $name: exit $got, want $want"
    sed 's/^/     /' "$work/$name.log"
    failures=$((failures + 1))
  fi
}
mkdir "$work/range"
range_git init --quiet
printf 'one\n' >"$work/range/file.txt"
range_git add file.txt
range_git commit --quiet -m "chore: add the file"
range_base="$(range_git rev-parse HEAD)"
printf 'server: %s\n' "$(ip 10 1 2 3)" >"$work/range/file.txt"
range_git commit --quiet --all -m "chore: add an address"
printf 'two\n' >"$work/range/file.txt"
range_git commit --quiet --all -m "chore: remove the address"
range_clean="$(range_git rev-parse HEAD)"
printf 'three\n' >"$work/range/file.txt"
range_git commit --quiet --all -m "chore: add a line"
range_head="$(range_git rev-parse HEAD)"
expect_range 1 range-address-removed-by-a-later-commit "--log-opts=$range_base..$range_head"
expect_log range-address-removed-by-a-later-commit "private-ipv4"
expect_range 0 range-clean-commits "--log-opts=$range_clean..$range_head"
expect_range 0 range-staged-changes-only --pre-commit --staged

echo "$((cases - failures)) of $cases cases passed"
[ "$failures" -eq 0 ]
