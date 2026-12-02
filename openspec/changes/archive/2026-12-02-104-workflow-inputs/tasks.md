# Tasks

## 1. The input requirements-file of ansible.yml

Kind: other.

- [x] 1.1 Add the input and the step `Install the collections` to `.github/workflows/ansible.yml`, the fixture files `requirements.yml` and `needs-collection.yml`, the target `syntax`, and the call of `ci.yml`
  - Verification: `$ actionlint`, and in `tests/fixtures/ansible/` `ansible-galaxy collection install -r requirements.yml && make syntax lint` exit 0

## 2. The input renovate-config-files of lint.yml

Kind: other.

- [x] 2.1 Add the input and the step `Validate the extra Renovate config files` to `.github/workflows/lint.yml`, the fixture `tests/fixtures/renovate/extra.json`, and the call of `ci.yml`
  - Verification: `$ actionlint` and `$ zizmor --offline .github/` exit 0

## 3. Documents

Kind: other.

- [x] 3.1 Describe both inputs and the install step in README.md, and the gate job of a caller as a shell condition
  - Verification: `$ git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict` exits 0
