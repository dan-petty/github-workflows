# Tasks

## 1. The replaced jobs go away

Kind: other.

- [x] 1.1 Delete the jobs `actions`, `shell` and `k8s` of `.github/workflows/ci.yml`, the zizmor step and the zizmor install of the job `yaml`, and the filters and outputs `actions` and `shell`, and remove the two jobs from `needs` and `allowed-skips` of the job `gate`
  - Verification: `$ mise exec -- actionlint` exits 0
  - Verification: `$ mise exec -- zizmor --offline .github/` exits 0
  - Verification: `$ .venv/bin/yamllint --strict .` exits 0
  - Verification: `$ mise exec -- yq -o=json .github/workflows/ci.yml | mise exec -- jq -e '(.jobs | keys - ["gate"]) == (.jobs.gate.needs | sort)'` exits 0
  - Verification: `$ mise exec -- yq -o=json .github/workflows/ci.yml | mise exec -- jq -e '([.jobs | to_entries[] | select(.value.if and .key != "gate") | .key] | sort) == (.jobs.gate.steps[0].with."allowed-skips" | split(", ") | sort)'` exits 0

## 2. Documents

Kind: other.

- [x] 2.1 Name no deleted job in `README.md`, change the example of rule 9 of `AGENTS.md` to `CI gate`, and correct the comment of `.github/zizmor.yml`
  - Verification: `$ git grep -nE '^\| (K8s|actionlint|shellcheck) \||.K8s.([ .,]|$)|job YAML' -- README.md AGENTS.md .github/zizmor.yml` exits 1 and prints nothing
  - Verification: `$ mise exec -- scripts/private-data-scan.sh dir .` exits 0

## Workflow follow-up

- Live check on the draft pull request: the head has no check run `K8s`, `actionlint` or `shellcheck`, and `CI gate` succeeds. A scratch commit with a shellcheck finding in a tracked `*.sh` file fails `Workflows / Lint` and `CI gate`; remove the commit.
- The live check of a pull request that changes only a Markdown file stays in #43.
- The concurrency group of `ci.yml` stays as it is. #52 changes it.
