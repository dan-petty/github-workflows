# Design

## Decisions

- **Delete the whole file.**: Each entry of `.github/actionlint.yaml` is a work-around for actionlint 1.7.12. With no config file, actionlint uses its defaults, and `actionlint` exits 0 on the workflows.
- **Keep the actionlint of the devtools image.**: dan-petty/devtools pins `github:kjanat/actionlint` with its checksums in `mise.lock`, and Renovate updates it there. This repository installs no tool (AGENTS.md rule 7).

## Rejected alternatives

- **Change `mise.toml` and `mise.lock` to `jactionlint`, as the issue asks.**: This repository has no mise files since the devtools image change (`README.md`, "Tools"), and AGENTS.md rule 7 forbids them.
- **Keep one ignore entry until the job Lint fails without it.**: `actionlint` 1.17.1 of the image exits 0 with no entry, so no entry stays.
