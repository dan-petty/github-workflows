# Proposal

## Why

A major version of PostgreSQL merges itself (#332). The shared preset turns on automerge for each update and has no exception for this image. The owner rule in dan-petty/devops-cli#5094 says that a database major is never a pin-only update, and the `CONTRIBUTING.md` of dan-petty/devops-cli still says that such a major waits for an approval. The shared rule that held it left with the approval gates in #211. dan-petty/danielpetty.com kept a hold of its own in its `.github/renovate.json`.

CloudNativePG runs `pg_upgrade` for such an update. Its documentation says that a backup from before the upgrade cannot restore a point in time after it, and that new archive files may overwrite old ones when the archive keeps its name.

## What Changes

- `renovate/k8s.json` holds a major of `ghcr.io/cloudnative-pg/postgresql` for an approval on the Dependency Dashboard. A minor and a digest update still merge themselves.
- `tests/test-renovate-presets.sh` checks both directions.

The change fits one pull request.

## Impact

- `renovate/k8s.json`, `renovate/README.md`, `tests/test-renovate-presets.sh`
- The rule reaches each repository that extends the preset at its next Renovate run. It stops no open pull request.
- dan-petty/danielpetty.com turns the update off with a rule of its own (`.github/renovate.json`, lines 9 to 18). It can delete that rule, and its dashboard then lists the update.
- The image `postgres` of Docker Hub gets each major as before. Only a local development setup uses it.

## Feasibility

- The case of the test fails before the rule and passes after it. `renovate-config-validator --strict` accepts the file.
- Renovate 45.51.0 ran on a test repository with two Clusters, an image catalog and a Helm value. 18.7 to 19.0 waited for an approval in each of them, and 18.6 to 18.7 opened its pull request. After an approval, the pull request of 19.0 opened.

## Existing Tool Considered

`dependencyDashboardApproval` is a setting of Renovate, which #197 already used for this image. The change builds no code and deletes no internal code.
