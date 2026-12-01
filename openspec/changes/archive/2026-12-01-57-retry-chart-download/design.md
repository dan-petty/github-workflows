# Design

## Decisions
- Retry the commands that download the dependencies of a chart, `helm repo add` and `helm dependency build`, as one attempt. A finding of `helm lint`, kube-linter or trivy fails at once.
- A failed `helm repo add` fails its attempt, and its error stays in the log.
- Three attempts, 5 s apart. In the probe of the proposal, each expired link was new 5 s later. In run https://github.com/dan-petty/infra/actions/runs/46557473616 of a consumer, the render step took 51 s of its limit of 5 minutes.
- Each attempt downloads each dependency of the chart again. The test charts of the callers have one dependency.
- Retry each failure of the command. The script reads no text of an error, so a new message of helm changes nothing.
- No setting for the number or the delay: no caller can set an environment variable of the called job, and no consumer asked for an input.
- A notice for each failed attempt, so a run that passed after a retry shows it.
- The test uses the pinned helm with a chart repository on the loopback address, served by `python3`, which the runner image and the devcontainer have. So the test checks how helm reads the status 618.

## Rejected alternatives
- `nick-fields/retry` on the render step: see "Existing Tool Considered" of the proposal.
- A cache of charts between runs (`actions/cache` with the content cache of helm): a run with a new chart version still downloads it once, and a cache that a pull request can write is a new risk for each caller.
- A download of each chart with `curl --retry` before helm: the script would have to resolve each repository and version, which helm does.
- `helm repo add` one time, before the attempts: with a `Chart.lock`, one failed index download then fails each attempt.
- A number of attempts that grows with the number of dependencies: a test chart has one dependency.
- A retry of `kustomize build` for the `helmCharts` of a root: no run that failed used it. A caller can move such a chart into a test chart.
