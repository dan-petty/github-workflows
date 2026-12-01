# Design

## Decisions
- The job `workflows` is the one run of actionlint, shellcheck and zizmor in CI. It has no condition, so `CI gate` requires its success on each event.
- The job `gate` reports the result of the Kubernetes validation. It needs `changes` and `k8s-validate`, so a failure or a cancel of one of them fails `CI gate`.
- The row `K8s` of the checks table in `README.md` gets the name `K8s run`, the job whose command it gives.
- `README.md` keeps the advice to require a gate job for a call that a condition can skip, with the job `CI gate` as the example.
- Rule 9 of `AGENTS.md` changes here, because the deletion makes its example wrong.

## Rejected alternatives
- Keep the job `K8s` as a second name for the same results. Rejected: ruleset 28268030 does not require it (`GET /repos/dan-petty/github-workflows/rulesets/28268030`, 2026-12-01).
- Keep the jobs `actionlint` and `shellcheck`. Rejected: they run the linters of the same `mise.lock` on the same files as `Workflows / Lint`, which runs on each event.
- Keep the zizmor step of the job `YAML`. Rejected: `zizmor --offline .github/` of `lint.yml` audits the folder of that step and more.
- Change the concurrency group of `ci.yml` here. Rejected: it is a defect of its own, with its own issue (#52), and its type is `fix`.
- Close #43 with this change. Rejected: its live check needs a pull request that changes only a Markdown file, and this change changes workflow files.
