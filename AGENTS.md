# github-workflows — AI Agent Instructions

github-workflows holds the reusable GitHub Actions workflows and the Copier repository template of the repositories of dan-petty, and the checks that test them.

This file is the single source of truth for AI agent instructions. [CLAUDE.md](./CLAUDE.md), [GEMINI.md](./GEMINI.md) and [.github/copilot-instructions.md](./.github/copilot-instructions.md) are thin pointers to this file.

## Rules for every task

1. Branch from `main` and open a pull request for every change. Open it as a draft with `devops pr create`, and close its one issue (`Closes #<issue>`).
2. Plan each item as the OpenSpec change `openspec/changes/<issue>-<slug>/`, and archive the change in the last commit with `devops openspec archive <change>`.
3. Write the test before the code.
4. Before you push, run the command of each CI job whose files your change touches (README.md, "Checks").
5. Keep secrets and private data out of the repository: use `example.com` and the RFC 5737 addresses in all templates. Keep the private-data guard passing.
6. Pin consumers at the commit of a release tag `vX.Y.Z`, with the tag in a comment, never at `main`. This repository calls its own workflows with `./.github/workflows/<workflow>.yml`.
7. Run the checks with the tools of the devtools image (README.md, "Tools"). Install no tool with a package manager, and add no `mise.toml`, `mise.lock`, `uv.lock` or `package-lock.json`.
8. Change a file that the template renders in `templates/repository/` or in `copier.yml`, and keep the cases of `tests/test-repository-template.sh` passing.
9. Keep the names of the jobs that a ruleset requires, such as `PR title / Semantic PR title` and `CI gate`.
10. Write the pull request title and each commit subject that lands on `main` as a Conventional Commit. release-please reads their types for the next release version (README.md, "Releases"). A change of a workflow input or a template question that a caller must follow is a breaking change.
11. Use `devops gh` and `devops pr`, never bare `gh`. A person keeps only 7 steps: the merge of a pull request outside homelab (homelab agents merge per the owner rule of 2026-11-27), seeing a secret value, physical work on hardware, a release, the rotation of a credential that was exposed or that needs a login at a provider, a risk accepted for longer than the 14-day ignore limit of SECURITY.md, and any edit of config.yaml. An agent does each other step that a command can do. Each agent step names the command, one number or testable limit, and a review: an agent compares at least 2 options against a named best-practice source before the step, or a second agent in a separate session checks the result against the acceptance criteria and posts one comment after. If a check fails, the agent retries 1 time, then stops and comments the evidence. The rule is that of [SECURITY.md#agent-steps](https://github.com/dan-petty/devops-cli/blob/main/SECURITY.md#agent-steps) of devops-cli.

## Where to look

| When you | Read |
| --- | --- |
| Start a task or look up a rule | [README.md](./README.md) |
| Call or change a reusable workflow | [README.md](./README.md), "Call the reusable workflows" |
| Change the repository template | [templates/README.md](./templates/README.md) |
| Make a release or choose a commit type | [README.md](./README.md), "Releases" |
| Run a check | [README.md](./README.md), "Checks" |
| Plan an item as an OpenSpec change | [openspec/config.yaml](./openspec/config.yaml), [openspec/specs/](./openspec/specs/) |
