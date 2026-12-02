# Proposal

## Why

The step `trivy` of `scripts/k8s-validate.sh` runs `trivy config` in the folder of the caller, so trivy reads the default `.trivyignore` of that folder (#46). That file needs no `statement` and no `expired_at`, so a HIGH finding can go away with no written judgment. `README.md` tells that an empty input gives no ignore file, so the step and the document disagree. The step now reads only the file of the input, and `README.md` states that behavior.

## What Changes

- Run `trivy config` of the step `trivy` of `scripts/k8s-validate.sh` in the work folder of the run, which holds no file of the caller, so trivy reads no default `.trivyignore` of the caller root.
- Give the rendered folder and the file of the input `trivy-ignorefile` to `trivy config` as absolute paths, so the input file keeps working with a relative path.
- Write the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.` when the caller root holds a `.trivyignore` and the input is empty.
- Add the three cases of a caller root `.trivyignore`, of a relative input path and of the note to the new test `tests/test-k8s-validate-trivy.sh`.
- Run `tests/test-k8s-validate-trivy.sh` in the job `k8s-script` of `.github/workflows/ci.yml`, and add its path to the `k8s` filter of the job `changes`.
- State the new behavior in the `trivy-ignorefile` row of `README.md`, and name the new test in the `K8s script` row of its checks table.
- Add two requirements to the capability `shared-workflow-k8s-validate`, and no requirement of compatibility with the old behavior.
- Keep the `trivy-ignorefile` row of `README.md` out of the spec delta: a document alone changes no behavior that a consumer observes, and a scenario of the row has no behavior task.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: The step trivy reads no ignore file of the caller root, The step trivy notes a caller root ignore file

## Impact

- Code: `scripts/k8s-validate.sh`, `.github/workflows/ci.yml`
- Documents: `README.md`
- Tests: `tests/test-k8s-validate-trivy.sh`

## Feasibility

- The premise holds at the staged commit. `scripts/k8s-validate.sh:204:check_trivy() {` defines the step, and `scripts/k8s-validate.sh:214:trivy config --exit-code 1 --severity HIGH,CRITICAL "${ignore[@]}" "$RENDERED"` runs trivy with no `--ignorefile` when the input is empty, so trivy reads the default `.trivyignore` of the current folder.
- The step keeps the file of the input. `scripts/k8s-validate.sh:211:ignore=(--ignorefile "$trivy_ignore_file")` shows the option, and `tests/test-k8s-validate.sh:299:run 1 "trivy: the findings fail with no ignore file" env RENDERED="$work/trivy" "$validate" trivy` shows that a run with no ignore file fails.
- The `trivy-ignorefile` row promises the wrong behavior: `README.md:290:Empty gives no ignore file.` The job promises to read no config file of the caller: `README.md:265:reads no config file of the caller except the ones that the inputs below name.`
- The input reaches the script as an environment variable: `.github/workflows/k8s-validate.yml:128:TRIVY_IGNORE_FILE: ${{ inputs.trivy-ignorefile }}`. The step of the job runs in the checkout of the caller, so the current folder of the script is the caller root.
- The existing trivy cases run the step on a folder that the test writes: `tests/test-k8s-validate.sh:268:trivy_step() {`. The first case of that file renders a chart with `helm`: `tests/test-k8s-validate.sh:86:run 0 "a test chart renders" env HELM_CHARTS="$template/test-chart" RENDERED="$out" "$validate" render`, and `tests/test-k8s-validate.sh:62:got="$(yq "$3" "$2" 2>&1)" || true` shows that the file also calls `yq`.
- `helm`, `kustomize` and `yq` are no tools of the runner: the runner capabilities list `helm` and `kustomize` as `NOT_IN_RUNNER`, and the pod has a read-only root and no container engine. So no group runs `tests/test-k8s-validate.sh`. Group 1 creates `tests/test-k8s-validate-trivy.sh`, which needs only `bash`, `env`, `find`, `mktemp` and `trivy` of the runner image.
- The review finding is answered. It was: "Scenario 'The row tells the read of no default file' of requirement 'The README row of the trivy ignore file tells the behavior' has no behavior task." The plan now adds no requirement for the `trivy-ignorefile` row of `README.md`, so that scenario is gone. Each remaining scenario names the command `bash tests/test-k8s-validate-trivy.sh`, and the `verify` of group 1 runs that test module, so each scenario has its proof.
- The job `K8s script` runs the test file in the devtools image: `.github/workflows/ci.yml:284:k8s-script:` and `.github/workflows/ci.yml:308:run: tests/test-k8s-validate.sh`. Group 2 adds the new file to the `k8s` filter, which holds `.github/workflows/ci.yml:56:- tests/test-k8s-validate.sh`, and adds a step that runs it.
- `read_spec` of `shared-workflow-k8s-validate` lists seven requirements, and none names the step `trivy`, so the change adds two requirements and modifies none.
- The probe confirms each cited path: "The path `scripts/k8s-validate.sh` is a file of the staging commit.", "The path `tests/test-k8s-validate.sh` is a file of the staging commit." and "The path `README.md` is a file of the staging commit."
- The issue cites `mise.lock` for trivy 0.76.2: "The path `mise.lock` is no file of the staging commit. Commit f1a4953 2026-12-01 feat(ci)!: run the workflows in the devtools image (#98) deleted or renamed it." The plan claims no trivy version, so the deleted file blocks nothing.
- The issue names `k8s-validate.yml` at the root: "The path `k8s-validate.yml` is no file at the root of the staging commit. These files of the commit are candidates: `.github/workflows/k8s-validate.yml`. No commit in the history deleted or renamed it." The plan changes no workflow input; group 2 changes `.github/workflows/ci.yml`.
- `find_issues` for `trivy ignore file` lists only `#46`, this item, and `find_issues` for `k8s-validate` lists no open item that changes the step `trivy`, so the plan has no dependency. The context lists no overlap and no metric sender.
- Group 1 runs `uv run devops ci test tests/test-k8s-validate-trivy.sh`. `devops` and `bash` are of the runner image. The new test calls `env`, `find`, `mktemp` and `trivy` of the runner image, so it needs no `NOT_IN_RUNNER` program. A case that fails is the class `test`, and a missing program is the class `refused_tool`.
- `trivy config` of the new test reads its checks bundle: with no cache and no network it stops with the class `provider`. The test runs `scripts/k8s-validate.sh` of the checkout, so it needs a checkout of the repository and no client of a service.
- Group 2 runs `uv run devops ci --check --only actionlint,zizmor`. `actionlint` and `zizmor` are of the runner image, and a fault is the class `lint`.
- Group 3 runs `uv run devops ci docs`. `rumdl` is of the runner image, and a fault is the class `lint`.
- The pod has a read-only root and no container engine, so each test writes its files under `mktemp -d`.
- The first checks of the implementation against the real system: group 1 runs `uv run devops ci test tests/test-k8s-validate-trivy.sh` and stops on a case that is not `ok`; group 2 runs `uv run devops ci --check --only actionlint,zizmor`; group 3 runs `uv run devops ci docs`.
- A live run of `k8s-validate.yml` on a GitHub runner is not checked. The other default files that a tool of the job reads from the caller root are not checked: the plan changes the step `trivy` only.
- The done-when of the issue holds after the change: with an empty input, the step exits 1 when the caller root holds a `.trivyignore`, and the new row of `README.md` tells that behavior.

## Existing Tool Considered

trivy (Apache-2.0, maintained, of the devtools image) covers the need with its `config` command and the folder in which it runs, as the issue names. The change adopts it and builds no code of its own, so it costs no build or upkeep time. The change deletes no internal code.

## Dependencies

None.
