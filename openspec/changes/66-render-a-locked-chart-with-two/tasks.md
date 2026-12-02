# Tasks

## 1. Add the case of a locked chart with two HTTP repositories

Kind: manifest. Reads: `tests/test-k8s-validate.sh`, `scripts/k8s-validate.sh`, `tests/fixtures/charts/example/Chart.yaml`. Changes: `tests/test-k8s-validate.sh`.

- [ ] 1.1 Write the case `a locked chart with two HTTP repositories renders` first; it fails until the render adds each HTTP repository of the chart file
  - Verification: `$ uv run devops ci test tests/test-k8s-validate.sh` fails on the base
- [ ] 1.2 In `tests/test-k8s-validate.sh`, start a second chart repository on the loopback address: write a chart folder with the chart name `second` and one ConfigMap template, package it with `helm package` into a second served folder, write its index with `helm repo index`, and start a second instance of the server script of the file with its own state folder and port file. Add the case `a locked chart with two HTTP repositories renders`: a chart folder with a name other than test-chart, whose two dependencies have distinct names, one from the served folder of the fixture chart and one from the second served folder; write its lock file with `helm dependency update` against a repository configuration that holds both repositories; delete its charts folder; then run the render with `HELM_REPOSITORY_CONFIG` and `HELM_REPOSITORY_CACHE` in the work folder of the test, with a repository configuration file that does not exist yet. Assert the exit code 0, the ConfigMap of each dependency under the render folder, and the two URLs in the repository configuration file. Add the case `a second render with one repository configuration passes` on the same chart and the same configuration file, delete its charts folder again, render again, and assert the exit code 0 and that the file holds two entries. In the case `a test chart renders`, write an empty file that `HELM_REPOSITORY_CONFIG` names and assert that the file holds no entry after the render. Update the list of cases in the header of the file
  - Verification: `$ uv run devops ci test tests/test-k8s-validate.sh` passes

## 2. Add the case of a repository that helm cannot add

Kind: manifest. Reads: `tests/test-k8s-validate.sh`, `scripts/k8s-validate.sh`. Changes: `tests/test-k8s-validate.sh`.

- [ ] 2.1 Write the case `an unreachable repository stops the render` first; it fails until the render prints the chart and the URL of the repository that helm cannot add
  - Verification: `$ uv run devops ci test tests/test-k8s-validate.sh` fails on the base
- [ ] 2.2 In `tests/test-k8s-validate.sh`, add the case `an unreachable repository stops the render`: a chart with one dependency on the unreachable repository http://localhost:1, and `HELM_REPOSITORY_CONFIG` and `HELM_REPOSITORY_CACHE` in the work folder of the test; run the render with the wanted exit code 1, and assert that its output holds the line `helm repo add failed for http://localhost:1`. Add the case to the list of cases in the header of the file
  - Verification: `$ uv run devops ci test tests/test-k8s-validate.sh` passes

## 3. Add each HTTP repository of the chart and name a failed add

Kind: other. Reads: `scripts/k8s-validate.sh`, `tests/test-k8s-validate.sh`. Changes: `scripts/k8s-validate.sh`.

- [ ] 3.1 In `scripts/k8s-validate.sh`, replace the read of the first dependency in `dependency_build` with a loop over each dependency of the chart file, inside each of the three attempts. Read the dependencies with `yq` and a `while read` loop. For each dependency whose repository URL is HTTP or HTTPS, run `helm repo add` with the name of the dependency, the URL of its repository and `--force-update`, with its standard output on the null device. When an add fails, print the chart and the URL of the repository on standard error and fail the attempt, so that attempt runs no `helm dependency build`. Keep the notice of a failed attempt, the sleep of 5 s, and the message that names the chart and the number of attempts after the third attempt, so the render exits 1 and its output names the URL. Update the comment of the function
  - Verification: `$ uv run devops ci test tests/test-k8s-validate.sh` passes

## 4. State the repository loop in the README

Kind: other. Reads: `README.md`. Changes: `README.md`.

- [ ] 4.1 Replace the render paragraph of `README.md` with text that states that the render adds each HTTP repository of the dependencies of a chart with `helm repo add`, one call for each repository, before it runs `helm dependency build`, that a dependency whose URL is not HTTP gets no add, and that a failed add names the chart and the URL of its repository and stops the render after the third failed attempt
  - Verification: `$ uv run devops ci docs` passes
- [ ] 4.2 Edit the render paragraph of `README.md`
  - Verification: `$ uv run devops ci docs` passes
