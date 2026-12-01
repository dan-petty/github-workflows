# Tasks

## 1. Add the workflows permission to the release token

Kind: other. Reads: `.github/workflows/release.yml`, `.github/workflows/release-caller.yml`. Changes: `.github/workflows/release.yml`.

- [ ] 1.1 In the step `Mint the token of the release App` of `.github/workflows/release.yml`, add `permission-workflows: write` after `permission-pull-requests: write`. Edit the comment above the permissions: the token also gets the workflows permission, because GitHub refuses to create a release tag of a commit whose workflow files differ from main without it. Add no other change, and run this check by hand: In the repository root, run `mise exec -- actionlint`. Then run `mise exec -- zizmor --offline .github/workflows/`. Both commands must exit 0 and print no finding for `.github/workflows/release.yml`. Then a person grants Workflows read and write to the release App and re-runs the Release workflow on main.
