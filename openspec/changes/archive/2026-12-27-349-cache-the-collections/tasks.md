# Tasks

## 1. The cache of the collections

Kind: workflows. Changes: `.github/workflows/ansible.yml`, `tests/fixtures/ansible/requirements.yml`, `README.md`.

- [x] 1.1 Restore the collections, install them only with no cache for the digest, and save them before the checks
  - Verification: `$ actionlint .github/workflows/ansible.yml .github/workflows/ci.yml`
  - Verification: `$ zizmor --offline .github/workflows/ansible.yml`
- [x] 1.2 Take the collection of the fixture from its git repository at an exact version
  - Verification: `$ cd tests/fixtures/ansible && ansible-galaxy collection install -r requirements.yml && make syntax lint`
- [x] 1.3 Name the cache and its two rules in the README
  - Verification: `$ git grep -c "actions/cache" -- README.md` prints `README.md:2`

## 2. After the merge

- Pending an agent: run the pull request checks of this change a second time with `devops gh api -X POST repos/dan-petty/github-workflows/actions/runs/<run>/rerun`. In the second run, `Ansible targets / Ansible` shows `Restore the collections` with `Cache restored` and skips `Install the collections`. The result goes to #349.
