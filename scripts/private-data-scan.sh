#!/usr/bin/env bash
# The private-data guard of the reusable workflow .github/workflows/private-data.yml and of the
# pre-commit hook private-data-guard. It runs gitleaks with the shared rules of .gitleaks.toml of the
# checkout that holds this script. When the environment variable PRIVATE_DOMAINS holds domains, one
# on each line, the guard also runs the rule private-domain, which refuses each of these domains and
# each of their subdomains. In CI, PRIVATE_DOMAINS comes from the Actions secret of the same name.
# The domains go only into a temporary config file, never into the repository or the log. gitleaks
# redacts each finding in its output.
#
# A repository adds its own rules and allowlists with a gitleaks config that extends the shared rules
# ([extend] path), and names that config in the environment variable GITLEAKS_CONFIG. The path is
# relative to the folder of the run. The job of private-data.yml checks out the shared rules into
# .workflow-source at the root of the repository, and takes the config of its input gitleaks-config.
#
# Usage: scripts/private-data-scan.sh <gitleaks command> [<argument>...]
#   scripts/private-data-scan.sh dir .                       # scan the files of the tree
#   scripts/private-data-scan.sh git --pre-commit --staged   # scan the staged changes
# Exit codes: 0 no finding, 1 a finding (gitleaks), 2 PRIVATE_DOMAINS holds a line that is no
# domain name, or GITLEAKS_CONFIG names no file or a config without the rule private-ipv4.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
config="${GITLEAKS_CONFIG:-$root/.gitleaks.toml}"
if [ ! -f "$config" ]; then
  echo "GITLEAKS_CONFIG names no file: $config" >&2
  exit 2
fi

# warn MESSAGE: an annotation and a line of the job summary in GitHub Actions, else a line on stderr.
warn() {
  if [ -n "${GITHUB_ACTIONS-}" ]; then
    echo "::warning title=Private-data guard::$1"
    if [ -n "${GITHUB_STEP_SUMMARY-}" ]; then
      printf '> [!WARNING]\n> %s\n' "$1" >>"$GITHUB_STEP_SUMMARY"
    fi
  else
    echo "warning: $1" >&2
  fi
}

domains=()
line_number=0
while IFS= read -r line || [ -n "$line" ]; do
  line_number=$((line_number + 1))
  line="$(printf '%s' "$line" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')"
  [ -z "$line" ] && continue
  if ! [[ "$line" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$ ]]; then
    # The message names the line only: the value can be a private domain.
    echo "Line $line_number of PRIVATE_DOMAINS is not a domain name." >&2
    exit 2
  fi
  domains+=("${line//./\\.}")
done <<<"${PRIVATE_DOMAINS-}"

if [ "${#domains[@]}" -gt 0 ]; then
  alternation="$(
    IFS='|'
    echo "${domains[*]}"
  )"
  work="$(mktemp -d)"
  trap 'rm -rf "$work"' EXIT
  # The rule takes the name in its group 1: the domain with each subdomain, between two characters
  # that cannot be part of a name.
  cat "$config" - >"$work/gitleaks.toml" <<EOF

[[rules]]
id = "private-domain"
description = "A domain of PRIVATE_DOMAINS, or a subdomain of one"
regex = '''(?i)(?:^|[^a-z0-9-])((?:[a-z0-9-]+\\.)*(?:${alternation}))(?:[^a-z0-9-]|\$)'''
secretGroup = 1
EOF
  config="$work/gitleaks.toml"
  echo "The rule private-domain refuses the ${#domains[@]} domains of PRIVATE_DOMAINS."
else
  warn "PRIVATE_DOMAINS is not set, so the rule private-domain did not run. The other rules ran. In CI, a repository admin adds the Actions secret PRIVATE_DOMAINS, with one domain on each line, and the caller passes it to private-data.yml."
fi

# A config of the repository can add to the shared rules, but a config that does not extend them
# runs the scan with no rule for private data. So the guard first gives the config one private
# address: gitleaks exits 3 when the rule private-ipv4 finds it. The address is built here, so this
# file holds no value that the guard refuses.
if [ -n "${GITLEAKS_CONFIG-}" ]; then
  status=0
  printf '%d.%d.%d.%d\n' 10 0 0 1 | gitleaks stdin --config "$config" --enable-rule private-ipv4 \
    --exit-code 3 --redact --no-banner --log-level error || status=$?
  if [ "$status" -ne 3 ]; then
    echo "$GITLEAKS_CONFIG does not give the rule private-ipv4. Extend the shared rules: [extend] path = \".workflow-source/.gitleaks.toml\"." >&2
    exit 2
  fi
fi

gitleaks "$@" --config "$config" --redact --verbose --no-banner
