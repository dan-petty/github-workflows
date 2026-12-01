#!/usr/bin/env bash
# The test script of the fixture of the reusable workflow opentofu.yml: a script of the caller that
# the workflow runs after the checks of the examples, with the tools of the caller on PATH.
set -euo pipefail

tofu version >/dev/null
trivy --version >/dev/null
