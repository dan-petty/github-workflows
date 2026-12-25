# Tasks

## 1. Hold the major of the database image

Kind: behavior. Changes: `tests/test-renovate-presets.sh`, `renovate/k8s.json`.

- [x] 1.1 A case fails when a major of the image merges itself, or when a minor update waits
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.2 The rule holds the major for an approval
  - Verification: `$ tests/test-renovate-presets.sh`
  - Verification: `$ renovate-config-validator --strict renovate/k8s.json`

## 2. Document the rule

Kind: documents. Changes: `renovate/README.md`.

- [x] 2.1 In `renovate/README.md`, the row of `k8s.json` names the hold and its reason, and the text about the schedule names the exception
  - Verification: `$ grep -n 'major version of the PostgreSQL image' renovate/README.md`

## Workflow follow-up

- dan-petty/danielpetty.com deletes its own rule, which turns the update off.
