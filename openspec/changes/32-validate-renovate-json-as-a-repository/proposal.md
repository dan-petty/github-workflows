# Proposal

## Why

Issue #32 reports two faults in the scenario `The config is valid` of the living spec of the template source: a fixed release `renovate@45.6.0` and a validator command with no `--no-global`. The staged tree already holds the corrected command, and `tests/test-repository-template.sh` holds no validator call, so the second change of the issue cannot be built. The third item of `Done when` does not hold: no check validates the Renovate config that the template renders, so a global option in it would pass.

## What Changes

- Add the Renovate config that the template renders to `renovate-config-files` of the job `workflows` of `.github/workflows/ci.yml`, beside the fixture path, so the step `Validate the extra Renovate config files` of the lint workflow validates it as a repository config.
- Keep the fixture path in the input, so the scenario `A valid extra file` of the living spec of the lint workflow stays true.
- Add no validator call and no version variable to the template test: the staged script holds no validator call, and `RENOVATE_VERSION` is no identifier of the staged tree.
- Change no living spec: the scenario `The config is valid` of the living spec of the template source already holds the command with `--no-global` and names no fixed release.
- Carry no spec delta: the only changed path is a workflow file, and the plan check refuses a spec delta for a workflow path.
- The change fits one pull request.

## Done when of the issue

Issue #32 has three items in `Done when`. This plan maps each item:

1. `git grep -nE 'renovate@[0-9]' -- openspec/specs` prints nothing. This item holds on origin/main at b403019. The plan changes nothing for it.
2. `mise exec -- tests/test-repository-template.sh` passes with `--no-global`. This item is obsolete. Commit f1a4953 removed the validator call, `RENOVATE_VERSION` and the `mise exec` line. The plan builds no replacement.
3. A rendered config with a global option makes the check fail. Group 1 delivers this item: the step `Validate the extra Renovate config files` validates `templates/repository/.github/renovate.json` as a repository config.

The implementation pull request delivers item 3 only. It closes issue #32 for item 3, and it states that item 1 already held and that item 2 is obsolete.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None.

## Impact

- Code: `.github/workflows/ci.yml`

## Feasibility

- The probes confirm the cited paths, word for word: "The path `openspec/specs/template-source/spec.md` is a file of the staging commit." and "The path `tests/test-repository-template.sh` is a file of the staging commit."
- The probes name the two Renovate configs, word for word: "These files of the commit are candidates: `.github/renovate.json`, `templates/repository/.github/renovate.json`." The file that the template renders is `templates/repository/.github/renovate.json`.
- The first change of the issue already holds: `search_code` for `renovate@` over `openspec/specs` answered `No match`, and the WHEN line holds the repository command: `openspec/specs/template-source/spec.md:31:- **WHEN** `renovate-config-validator --strict --no-global .github/renovate.json` runs on the repository`.
- The second change of the issue cannot be built. `search_code` for `RENOVATE_VERSION` answered `No match`, and `search_code` for `renovate-config-validator` lists no line of `tests/test-repository-template.sh`.
- `git_show` of f1a4953 (`feat(ci)!: run the workflows in the devtools image (#98)`) removed the check of the script: its diff holds `-check "defaults: renovate-config-validator --strict" \` and `- "$root/node_modules/.bin/renovate-config-validator" --strict "$work/defaults/.github/renovate.json"`. It also removed `-# - the config validator of Renovate, in strict mode, on .github/renovate.json,` and the line `mise exec -- tests/test-repository-template.sh`. The plan restores neither, because each would compensate for a premise that the staged tree refutes.
- The third item of `Done when` does not hold: `.github/workflows/ci.yml:191:renovate-config-files: tests/fixtures/renovate/extra.json` passes only the fixture, and the script holds no validator call: `tests/test-repository-template.sh:41:Run it from the repository root in the devtools image`.
- The extra run of the lint workflow validates each path of the input as a repository config: the comment of the step `Validate the extra Renovate config files` says `.github/workflows/lint.yml:114:# The action validates only the listed files when it gets config_file_path, so this second run`, and the input reaches the action as `config_file_path`: `.github/workflows/lint.yml:122:config_file_path: ${{ inputs.renovate-config-files }}`.
- The base spec states the failure that the plan relies on: `openspec/specs/shared-workflow-lint/spec.md:88:- **WHEN** the action runs with `config_file_path` set to a file that sets `autodiscover`` and `openspec/specs/shared-workflow-lint/spec.md:89:- **THEN** the step fails`.
- The base spec gives the live check of the step through the jobs endpoint, not the check-runs endpoint: `openspec/specs/shared-workflow-lint/spec.md:33:the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`` and `openspec/specs/shared-workflow-lint/spec.md:85:the live check of the steps of the job` gives the step `Validate the extra Renovate config files` with the conclusion `success`.
- The input takes one path on each line, relative to the root of the caller: `README.md:599:The input `renovate-config-files` adds a second validator run for Renovate config files at other` and `README.md:600:locations, such as shared presets: one path on each line, relative to the root of the repository.`
- The validator reads no preset that the config extends, so the extra run needs no network for `github>dan-petty/infra//renovate/base`: `README.md:597:needs a migration. It reads no preset that the config extends.`
- `read_file` of `templates/repository/.github/renovate.json` gives the keys `$schema`, `description` and `extends` only, with no Jinja expression and no global option, so the render is the same file. The living spec names the file as one that the repository owns after the first copy: `openspec/specs/template-file-owners/spec.md:10:except these files of `_skip_if_exists``.
- `references` for `tests/fixtures/renovate/extra.json` answered `files 5, lines 5`. Outside `openspec/changes/archive/` it lists `.github/workflows/ci.yml` at line 191 and `openspec/specs/shared-workflow-lint/spec.md` at line 84. The group changes the first, and the decision `Keep the fixture path in the input` keeps the second unchanged.
- The verify runs `uv run devops ci --check --only actionlint,zizmor`. The programs `uv`, `devops`, `actionlint` and `zizmor` are image tools of the runner capability list, so the pod needs a checkout of the repository, a read-only root and no network. A workflow defect makes the command exit non-zero.
- The plan calls no function whose arguments need a checkout, a client of a service or a network. The implementation runs each command on the checkout of the pull request.
- The runner capability list of the inputs names no `renovate-config-validator`, so a test of the plan cannot run the validator offline. The failure is proven by the base spec scenario and by the live check of the step.
- The first checks against the real system are `git grep -nE 'renovate@[0-9]' -- openspec/specs`, which prints nothing, and `uv run devops ci --check --only actionlint,zizmor`, which exits 0. Then the live check of the jobs of the run, `GET /repos/dan-petty/github-workflows/actions/runs/<run-id>/jobs`, gives the job `Workflows / Lint` with the step `Validate the extra Renovate config files` and the conclusion `success`.
- The failure of a config with a global option rests on the base spec scenario `An extra file with a global option` (`openspec/specs/shared-workflow-lint/spec.md:88`). The plan adds no manual edit of the template config, because a manual proof is not a check and a person could leave the global option in the template.
- `find_issues` with the terms `renovate-config-files` lists `#83 open feat(ci): add changes.yml, the shared path filter`. That item replaces the job `changes` of `.github/workflows/ci.yml` and changes no value of the input, so the plan records no dependency on it. The context lists no overlap, no metric sender and no issue dependency.
- The new plan answers the finding: it names the jobs endpoint of the run, which returns the steps of the job, and not the check-runs endpoint, which returns check runs only. The base spec scenario `A valid extra file` gives the step through that jobs endpoint: `openspec/specs/shared-workflow-lint/spec.md:85:the live check of the steps of the job`.

## Existing Tool Considered

The action suzuki-shunsuke/github-action-renovate-config-validator at the pinned commit 1e16042 runs renovate-config-validator with --strict on each path of `config_file_path` as a repository config. The change adopts it and builds no code.

## Dependencies

None.
