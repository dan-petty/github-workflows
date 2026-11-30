# Design

## Decisions
- The rules are in `.github/renovate.json` of this repository. Its layout decides which update a caller runs, and the shared preset serves repositories with other layouts.
- The workflow rule takes `.github/workflows/**` without `ci.yml`. A reusable workflow is thus released from its first update, and no list of workflow names can fall behind. The callers `pr-title-caller.yml` and `release-caller.yml` hold local `uses:` references only, so Renovate has nothing to update in them.
- The tool rule names each tool. `mise.toml` holds both kinds, and the `mise install --locked` step of a reusable workflow decides the kind of a tool, which Renovate does not read.
- `additionalBranchPrefix` divides each group of the preset, and each branch of one dependency, so one branch never holds two prefixes and its title gives one release type.

## Rejected alternatives
- A list of the workflow files in the rule: a new reusable workflow that nobody adds to the list gets `chore(deps)`, which fails with no message. This is the fault that the change removes.
- A tool rule that excludes the tools of the checks: a new tool of the checks would make releases that change no workflow, against the owner rule of dan-petty/infra#217.
- `semanticCommitType: fix` in place of `commitMessagePrefix`: the preset sets `commitMessagePrefix`, and Renovate 45.6.0 reads the semantic type only when no prefix is set (`compileCommitMessage` of `workers/repository/updates/generate.js`).
- A `groupName` for each kind in place of the branch prefix: each group of the preset and each tool with no group would need a second name, and one dependency of both kinds with no group would keep one branch.
- A change of `changelog-sections` in `release-please-config.json` that releases `chore`: it also releases each update of `ci.yml` and of a Python tool, against the same owner rule.
- The same rules in `renovate/base.json` of dan-petty/infra: each repository that extends the preset would get the prefix for its own files.
