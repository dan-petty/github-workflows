# Design

## Decisions

- Add the template file to the existing input `renovate-config-files` of the job `workflows`. The validator action and its `--strict` default are already in `lint.yml`, so the change needs no new step and no new tool.

## Rejected alternatives

- A test in `tests/test-repository-template.sh` that runs the Renovate validator on the render: the devtools image holds no Renovate validator (the change that moved the jobs into the image deleted that check), and the file has no `.jinja` suffix, so the render equals the source and the action already covers it.
- A hand-written key and type check of the file: the Renovate validator is the standard tool for this task.
