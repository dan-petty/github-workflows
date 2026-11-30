# Tasks

## 1. The release rules of Renovate

Kind: other.

- [x] 1.1 Add the three package rules to `.github/renovate.json`: the workflows of `.github/workflows/` other than `ci.yml`, the tools of `mise.toml` that a reusable workflow installs, and `templates/`, each with `commitMessagePrefix: "fix(deps):"` and `additionalBranchPrefix: "released-"`
  - Verification: `$ npx --yes --package renovate@45.6.0 -- renovate-config-validator --strict .github/renovate.json`
- [x] 1.2 Check the branches of a local Renovate run, before and after the rules
  - Verification: in a copy of the repository with an older pin of each kind, run `npx --yes --package renovate@45.6.0 -- renovate --platform=local` with `LOG_LEVEL=debug`, and read `branchName` of each update in the message `packageFiles with updates`. A GitHub lookup needs the token variable `RENOVATE_GITHUB_COM_TOKEN`; with no token, set the global options `githubTokenWarn: false` and a package rule with `overrideDatasource` to a custom datasource that lists the newer releases

## 2. Documents

Kind: other.

- [x] 2.1 Describe in the section "Releases" of README.md which update of Renovate makes a release, with its prefix and branch
  - Verification: read the section; `mise exec -- scripts/private-data-scan.sh dir .` exits 0

## Workflow follow-up

- Pending a person: after the merge, read the pull requests of the next Renovate run: an update of a reusable workflow has a branch `renovate/released-*` and the title `fix(deps):`, and its merge opens a release pull request.
