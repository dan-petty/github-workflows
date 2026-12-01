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

## 3. Live checks on the pull request

Kind: other.

- [x] 3.1 See `CI gate` succeed on a head of the pull request that has no check run `K8s`, `actionlint` or `shellcheck`
  - Verification: the check runs of the head commit (`devops gh api repos/dan-petty/github-workflows/commits/<sha>/check-runs`)
- [x] 3.2 See a commit with a shellcheck finding in a tracked `*.sh` file fail `Workflows / Lint` and `CI gate`, then remove the commit
  - Verification: the same check runs for that commit
- [x] 3.3 See a commit that skips the job `workflows` fail `CI gate`, then remove the commit
  - Verification: the same check runs for that commit, and the log of the job `CI gate`

## Workflow follow-up

- The live check of a pull request that changes only a Markdown file stays in #43.
- The concurrency group of `ci.yml` stays as it is. #52 changes it.
