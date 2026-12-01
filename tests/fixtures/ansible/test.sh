#!/usr/bin/env bash
# The test of the fixture collection example.fixture, as a caller keeps it. The script builds the
# collection, installs the archive into a temporary collections path, and runs the play greet from
# the installed collection. Run it from the folder of this file after `uv sync --locked`.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

export PATH="$root/.venv/bin:$PATH"
export ANSIBLE_HOME="$work/home"
export ANSIBLE_LOCAL_TEMP="$work/tmp"
export ANSIBLE_COLLECTIONS_PATH="$work/collections"
export ANSIBLE_NOCOLOR=1

ansible-galaxy collection build "$root/collection" --output-path "$work/build"
ansible-galaxy collection install "$work/build/example-fixture-1.0.0.tar.gz" -p "$work/collections"
output="$(ansible-playbook -i localhost, -c local example.fixture.greet)"
echo "$output"
grep -q 'Hello, world' <<<"$output"
