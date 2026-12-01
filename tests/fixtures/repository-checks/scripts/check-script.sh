#!/usr/bin/env bash
# A check of the fixture of the job "Repository checks" of k8s-validate.yml, which the job runs by
# its path. It fails when the job ran it from another folder than the one of the Makefile.
set -euo pipefail

test -f Makefile
test -f .fixture-installed
# The job removes the checkout of the workflow before the first check runs.
test ! -e "$(git rev-parse --show-toplevel)/.workflow-source"
