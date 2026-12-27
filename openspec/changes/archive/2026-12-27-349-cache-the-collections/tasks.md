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

- [x] 1.4 Run the checks of the pull request a second time. `Ansible targets / Ansible` restores the collections and skips `Install the collections` and `Save the collections`
  - Verification: `$ devops gh api -X POST repos/dan-petty/github-workflows/actions/runs/<run>/rerun`, then read the steps of the job in the second attempt
