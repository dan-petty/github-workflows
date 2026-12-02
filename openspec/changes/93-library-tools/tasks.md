# Tasks

## 1. Workflows and fixture

Kind: workflows.

- [x] 1.1 Install the tools of `opentofu.yml`, `ansible.yml` and the job `Repository checks` from the files of `job.workflow_sha`, and set `jq` as the tool of the fixture
  - Verification: `$ mise exec -- actionlint` and `$ mise exec -- zizmor --offline .github/` exit 0
- [x] 1.2 Delete `mise.toml` and `mise.lock` of `tests/fixtures/repository-checks/`
  - Verification: `$ make -C tests/fixtures/repository-checks install-fixture check-tool check-setup` exits 0 with `jq` of mise on `PATH`
- [x] 1.3 Add OpenTofu and tflint to the rule of `.github/renovate.json`
  - Verification: `$ mise exec -- node_modules/.bin/renovate-config-validator --strict` exits 0

## 2. Documents

Kind: documents.

- [x] 2.1 Remove the statements about the mise files of the caller from the README, the workflow headers, `mise.toml` and the specs
  - Verification: `$ grep -rn "mise.lock of the caller\|mise.toml of the caller" README.md .github mise.toml openspec/specs` prints nothing
