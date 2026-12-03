# Design

## Decisions

- **Run `trivy config` in the work folder of the run, and give the rendered folder and the file of the input as absolute paths.**: The work folder is a new temporary folder of each run, so it holds no `.trivyignore` of the caller, and the file of the input keeps working with an absolute path. The job `Validate` already promises to read no config file of the caller.
- **Write the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.` when the caller root holds a `.trivyignore` and the input is empty.**: A caller learns of the new behavior at its next run, and a caller that needs no ignore file is not stopped. The repository cannot list the callers that depend on the default file.
- **State the new behavior in the `trivy-ignorefile` row of `README.md`.**: The issue asks that the step and `README.md` agree, and the row is the document of the input.
- **Put the new cases in the new test `tests/test-k8s-validate-trivy.sh` and run it in the job `K8s script`.**: `tests/test-k8s-validate.sh` renders a chart with `helm` and calls `yq` in its first cases, so a case of the caller root `.trivyignore` in that file waits for the render cases and their fixtures. The new module needs `trivy` only, and it runs the step from a caller folder that it writes.
- **Give each scenario of the delta the new test module `tests/test-k8s-validate-trivy.sh` as its proof, and keep the `trivy-ignorefile` row of `README.md` out of the spec delta.**: A scenario with no code needs a group whose verification runs a test module. The group of the row changes a document only, so its verification runs `grep -n trivy-ignorefile README.md`, and a document alone changes no behavior that a consumer observes.
- **Leave `check_trivy` of `scripts/opentofu-check.sh` as it is.**: The README row of `opentofu.yml` tells the default read of that script, so the script and its document agree. This issue names the step of `k8s-validate.yml` only.

## Rejected alternatives

- **Pass `--ignorefile` of an empty file when the input `trivy-ignorefile` is empty.**: `scripts/k8s-validate.sh:207:if [ ! -f "$trivy_ignore_file" ]; then` shows that the step refuses a file that does not exist, so the plan would write a file of its own; the work folder of the run already holds no file of the caller.
- **Tell in `README.md` that trivy reads a root `.trivyignore`.**: The kube-linter input keeps a written judgment for each exception: `README.md:288:write the reason and the issue that removes the exclusion in a comment beside each name`. A bare `.trivyignore` has no `statement` and no `expired_at`, so a finding goes away with no judgment.
- **Write no note when the caller root holds a `.trivyignore` and the input is empty.**: `tests/test-k8s-validate.sh:299:run 1 "trivy: the findings fail with no ignore file" env RENDERED="$work/trivy" "$validate" trivy` shows that a run with no ignore file fails; without the note a caller sees the new findings with no reason for them.
- **Stop the step when the caller root holds a `.trivyignore` and the input is empty.**: A `.trivyignore` that no finding needs would stop each run. `README.md:290:Empty gives no ignore file.` shows that the input already lets a caller pass the file that it wants.
- **Add the new cases to `tests/test-k8s-validate.sh` and verify the group with that file.**: `tests/test-k8s-validate.sh:86:run 0 "a test chart renders" env HELM_CHARTS="$template/test-chart" RENDERED="$out" "$validate" render` shows that the first case renders a chart, which needs `helm` and the chart fixture, and `tests/test-k8s-validate.sh:62:got="$(yq "$3" "$2" 2>&1)" || true` shows that the file also calls `yq`. The new module runs the step `trivy` alone, so a failure of it names no other step.
- **Keep a requirement for the `trivy-ignorefile` row of `README.md`, with the check `grep -n trivy-ignorefile README.md` as its proof.**: `README.md:290:Empty gives no ignore file.` is the row, and `README.md:757:| K8s script |` shows that the job of that text runs a shell test. The group of the row changes the document only, so its `verify` runs no test module, and the scenario of the row has no behavior task.

## Unchanged references

- `scripts/opentofu-check.sh` (function definition): This issue names the step of `scripts/k8s-validate.sh` only, and the README row of `opentofu.yml` tells the default read of this script, so the script and its document agree.
