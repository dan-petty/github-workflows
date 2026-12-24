# Tasks

## 1. Titles that fit the check

Kind: behavior. Changes: `tests/test-renovate-presets.sh`, `renovate/base.json`.

- [x] 1.1 Seven cases fill in the title of an update and fail when it has more than 72 characters or no rule gives its topic
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.2 The rules name an action, a pre-commit hook, a module and a digest update in the short form
  - Verification: `$ tests/test-renovate-presets.sh`
  - Verification: `$ renovate-config-validator --strict renovate/base.json`
- [x] 1.3 A case fails when the image of a dev container has the word `feature` in its title
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 1.4 The rule of the Features matches only the dependency type `feature`
  - Verification: `$ tests/test-renovate-presets.sh`

## 2. One pull request for one release

Kind: behavior. Changes: `tests/test-renovate-presets.sh`, `renovate/base.json`.

- [x] 2.1 A case fails when the callers and the hooks of dan-petty/github-workflows get different groups
  - Verification: `$ tests/test-renovate-presets.sh`
- [x] 2.2 The rule of the callers also takes the hooks and sets the group `github-workflows`
  - Verification: `$ tests/test-renovate-presets.sh`

## 3. Document the names

Kind: documents. Changes: `renovate/README.md`, `README.md`.

- [x] 3.1 `renovate/README.md` names the short form of each kind of update, the titles that can stay too long, and the group
  - Verification: `$ grep -n 'middle part' renovate/README.md`
