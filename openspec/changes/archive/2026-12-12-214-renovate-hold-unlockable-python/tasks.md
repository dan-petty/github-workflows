# Tasks

## 1. Preset

Kind: other (config). Changes: `renovate/base.json`, `tests/test-renovate-presets.sh`.

- [x] 1.1 Write the two cases that fail on `main`.
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.2 Hold the pull request of a `pep621` update until `renovate/artifacts` is green, and leave `pep621` out of the group `python dependencies`.
  - Verification: `$ tests/test-renovate-presets.sh`
  - Verification: `$ npx --yes --package renovate@44.239.2 -- renovate-config-validator --strict --no-global renovate/base.json`

## 2. Documents

Kind: other (docs). Changes: `renovate/README.md`.

- [x] 2.1 Name the behavior in `renovate/README.md`.
  - Verification: `$ git diff --stat -- renovate/README.md`
