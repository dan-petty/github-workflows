# Tasks

## 1. Weekly schedule

Kind: behavior. Changes: `renovate/base.json`, `tests/test-renovate-presets.sh`, `renovate/README.md`.

- [x] 1.1 Add the case to `tests/test-renovate-presets.sh`, and see it fail without the rule
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.2 Add the rule to `renovate/base.json`
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.3 Name the schedule in `renovate/README.md`
  - Verification: `$ grep -q 'devtools/base' renovate/README.md`
