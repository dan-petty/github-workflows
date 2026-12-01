# Tasks

## 1. The push runs of main complete

Kind: other.

- [x] 1.1 Set the group and `cancel-in-progress` of `.github/workflows/ci.yml` with the expressions of the design, and give the reason in a comment
  - Verification: `$ mise exec -- actionlint` exits 0
  - Verification: `$ mise exec -- zizmor --offline .github/` exits 0
  - Verification: `$ .venv/bin/yamllint --strict .` exits 0
  - Verification: `$ mise exec -- scripts/private-data-scan.sh dir .` exits 0
  - Verification: manual check: push a second commit to a pull request while the run of its first commit is in progress. `devops gh run list` of the branch gives the first run the conclusion `cancelled`

## Workflow follow-up

- A standard form of this block for the CI workflow of each repository, in `README.md` and the repository template, stays in #58.
- Pending a person: after the merge, see two pushes to `main` that come within the time of one run give two runs with no conclusion `cancelled` (`devops gh api "repos/dan-petty/github-workflows/actions/workflows/ci.yml/runs?event=push&branch=main&per_page=5"`).
