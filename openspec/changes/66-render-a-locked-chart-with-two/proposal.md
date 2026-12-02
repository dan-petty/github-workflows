# Proposal

## Why

The job `Validate` of `.github/workflows/k8s-validate.yml` fails for a chart with two HTTP chart repositories and a lock file: the render step of `scripts/k8s-validate.sh` adds the repository of the first dependency only, and `helm dependency build` then stops with `no repository definition` (#66).

## What Changes

- The render step of `scripts/k8s-validate.sh` runs `helm repo add` once for each dependency of the chart file whose repository URL is HTTP or HTTPS, before it runs `helm dependency build`.
- A failed `helm repo add` prints the chart and the URL of its repository and fails the attempt; the adds run inside each of the three attempts, and the render stops with exit 1 after the third failed attempt, so its output names the URL.
- `tests/test-k8s-validate.sh` holds the case of a locked chart with two HTTP repositories, the case of a second render with one repository configuration, the assertion that a chart with a file repository writes no entry to the repository configuration, and the case of an unreachable repository.
- `README.md` states the loop over the HTTP repositories of the dependencies of a chart and the URL of a failed add.
- The change carries the spec delta of the capability `shared-workflow-k8s-validate`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: Every HTTP repository of a chart, One entry for each repository, A repository that is not HTTP, A repository that helm cannot add, A second render with one repository config, The render makes a failed chart download again

## Impact

- Code: `scripts/k8s-validate.sh`
- Documents: `README.md`
- Tests: `tests/test-k8s-validate.sh`

## Feasibility

- The probe line of the script of the issue is, word for word: The path `scripts/k8s-validate.sh` is a file of the staging commit.
- The probe line of the test of the issue is, word for word: The path `tests/test-k8s-validate.sh` is a file of the staging commit.
- The probe line of the cited workflow is, word for word: The path `k8s-validate.yml` is no file at the root of the staging commit. These files of the commit are candidates: `.github/workflows/k8s-validate.yml`. No commit in the history deleted or renamed it.
- The probe line of the cited lock file is, word for word: The path `Chart.lock` is no file of the staging commit. No commit in the history deleted or renamed it.
- The probe line of the cited chart file is, word for word: The path `Chart.yaml` is no file at the root of the staging commit. These files of the commit are candidates: `tests/fixtures/charts/example/Chart.yaml`. No commit in the history deleted or renamed it.
- The probe line of the other cited identifiers is, word for word: Not probed, the bound of 10 commands is reached: `http.server`, `AGENTS.md`, `lock.file`, `can.python3`, `Validate`, `main`, `HELM_REPOSITORY_CONFIG`, `HELM_REPOSITORY_CACHE`, `none`, `dependencies`, `name`, `alias`, `localhost`, `python3`
- `Chart.yaml` and `Chart.lock` are names that the test writes in its work folder, so no commit deleted a path that the issue cites: `tests/test-k8s-validate.sh:186:cp "$4" "$chart/Chart.lock"` writes the lock file of a case, and `tests/test-k8s-validate.sh:188:printf 'apiVersion: v2` writes the chart file.
- `read_file` of `scripts/k8s-validate.sh` confirms the premise of the issue: `scripts/k8s-validate.sh:134:.dependencies[0].repository` reads the first dependency of the chart file only, and `scripts/k8s-validate.sh:136:add=(helm repo add` adds that one repository.
- The comment of the function states the failure that the issue reports: `scripts/k8s-validate.sh:128:build stops at a repository that no helm repo add added`.
- The three attempts of the base requirement are in the staged code: `scripts/k8s-validate.sh:138:for attempt in 1 2 3; do`, `scripts/k8s-validate.sh:139:helm dependency build "$chart"; then`, `scripts/k8s-validate.sh:143:the dependency build failed (attempt $attempt of 3), next attempt in 5 s` and `scripts/k8s-validate.sh:147:the dependency build failed after 3 attempts`.
- The finding on the retry is answered: group 3 moves the adds inside the attempt loop, so a failed add fails its attempt, the adds run again on each of the three attempts, and the render stops with exit 1 after the third failed attempt with the URL of the repository in its output.
- The finding on the task order is answered: group 2 writes the case `an unreachable repository stops the render` before group 3 changes `scripts/k8s-validate.sh`, and the case asserts the message `helm repo add failed for http://localhost:1`, which the staged script does not print (`scripts/k8s-validate.sh:147:the dependency build failed after 3 attempts`), so the case fails first.
- The case of the failed add can pass before group 3 only through helm's own error text, so the case asserts the line of the script; the staged add keeps stderr: `scripts/k8s-validate.sh:139:if "${add[@]}" >/dev/null && helm dependency build "$chart"; then`.
- The test serves a chart repository on the loopback address and learns its port from a file: `tests/test-k8s-validate.sh:167:python3 -I "$work/chart-repository/serve.py"` and `tests/test-k8s-validate.sh:174:url="http://127.0.0.1:$(cat "$work/chart-repository/port")"`, so group 1 starts a second instance of that script for the second repository.
- The test makes a lock file and a chart package with helm: `tests/test-k8s-validate.sh:175:helm package "$fixtures/charts/example" --destination "$served"` and `tests/test-k8s-validate.sh:195:HELM_CACHE_HOME="$home/cache"`; the case `a test chart renders` uses the file repository of `tests/test-k8s-validate.sh:83:repository: file://$fixtures/charts/example`, and `tests/test-k8s-validate.sh:86:run 0 "a test chart renders"` is the case that group 1 gives an empty repository configuration.
- The list of cases in the header of the test is `tests/test-k8s-validate.sh:5:The cases: a test chart renders its one dependency with the values template of its folder; the`, which group 1 and group 2 update.
- `references` for `dependency_build` answers: References to 'dependency_build': files 1, lines 3. scripts/k8s-validate.sh: 3 (lines 124, 131, 162); the file is in the `changes` of group 3, and no other file names the function.
- `read_file` of `README.md` shows the paragraph to rewrite at `README.md:257:When the repository of the first dependency of a chart is an HTTP URL, the render adds it with`.
- `helm repo add`, `helm dependency build`, `helm dependency update`, `helm package` and `helm repo index` need a network to the chart repositories on the loopback address and a checkout of the repository; the test serves the repositories from its own server script and reads the port from a file.
- `uv run devops ci test tests/test-k8s-validate.sh` needs a checkout of the repository and the programs `uv`, `devops`, `bash`, `python3`, `yq`, `helm` and `kustomize`; `uv`, `devops`, `bash`, `python3` and `yq` are in the devtools image, and `helm` and `kustomize` are `NOT_IN_RUNNER` for the pod of the implement job, whose root is read-only and which holds no capability; the pod reports `refused_tool`, and the job `K8s script` runs the test in the devtools image (`.github/workflows/ci.yml:308:tests/test-k8s-validate.sh`, `.github/workflows/ci.yml:285:K8s script`).
- `uv run devops ci docs` needs a checkout of the repository, `uv` and `devops`, and it reads `README.md`.
- The failure classes of the plan are `test` for a failing case, `refused_tool` for an absent `helm` or `kustomize` in the pod of the implement job, and `timeout` for a render that hangs; the step of the job `K8s script` sets a limit of 5 minutes (`.github/workflows/ci.yml:307:timeout-minutes: 5`).
- The behavior of helm 4.3.2 with two HTTP repositories and a lock file is `not checked`: this run ran no command, and no probe line covers helm.
- The behavior of `HELM_REPOSITORY_CONFIG` and `HELM_REPOSITORY_CACHE` is `not checked`: the probe line lists both as not probed, and this run ran no helm command.

## Existing Tool Considered

`helm repo add` of helm (Apache-2.0, https://github.com/helm/helm) adds one HTTP chart repository per call, and the render step already calls it. No open tool adds every HTTP repository of a locked chart. The change writes a loop of about six lines of bash in `dependency_build`: about 1,500 tokens and 15 minutes to write and to test, and about 500 tokens a year to keep and to fix. It deletes no code.

## Dependencies

None.
