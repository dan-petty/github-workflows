# Tasks

## 1. The title check runs to its end

Kind: other.

- [x] 1.1 Delete the concurrency block of the job `semantic-title` of `.github/workflows/pr-title.yml` and its comment, and give the reason for no group in the header comment
  - Verification: `$ mise exec -- actionlint` exits 0
  - Verification: `$ mise exec -- zizmor --offline .github/workflows/` exits 0
  - Verification: on a pull request into `main`, change the title two times within some seconds; `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs?filter=all` of the head commit gives no cancelled title check run

## 2. Documents

Kind: other.

- [x] 2.1 Correct `README.md`, "Call the reusable workflows": only `release.yml` sets the concurrency of its job, and `pr-title.yml` and its caller set none
  - Verification: read the section; `.venv/bin/yamllint --strict .` and `mise exec -- scripts/private-data-scan.sh dir .` exit 0

## Workflow follow-up

- Each caller outside this repository gets the change when its pin moves to the release that holds it: the copier update of the template moves the pin of a rendered caller, and Renovate moves each other pin. Renovate and the copier update do this work, so it has no follow-up issue.
