# Proposal: try a failed chart download again in k8s-validate

## Why
A job `Validate` of `k8s-validate.yml` failed when one download of a Helm chart from a GitHub release failed with `618 jwt:expired` (#57). github.com answers a release asset with a redirect to a signed link of `release-assets.githubusercontent.com`. github.com can send a redirect from its cache after the token of the link has expired. The download host then answers with the status 618, and the render step stops the job. A person must run the job again.

The script runs `helm repo add` before `helm dependency build` and ignored its failure. With a `Chart.lock`, `helm dependency build` stops at a repository that no `helm repo add` added, so one failed download of the repository index fails each build after it.

## What Changes
- The render step of `scripts/k8s-validate.sh` runs `helm repo add`, for an HTTP repository of the first dependency, and `helm dependency build` of a chart up to three times, 5 s apart. Each failed attempt but the last gives a notice. After the third failed attempt, the step stops and names the chart and the number of attempts.
- The step shows the error of a failed `helm repo add`, and the failure fails its attempt.
- `tests/test-k8s-validate.sh` has the cases of a chart repository on the loopback address that answers a chart download or an index download with 618.
- `README.md` states the attempts, and that the test needs `python3`.
- The change fits one pull request.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `shared-workflow-k8s-validate`: the render makes a failed chart download again.

## Impact
- A caller gets the change with the next release of its pin. No input, output or check name changes.
- A chart that fails each attempt runs two more attempts, 5 s apart, before the job fails. This includes an error that a later attempt cannot repair, such as a `Chart.lock` that does not agree with `Chart.yaml`.
- An attempt with a download that hangs waits for the HTTP timeout of helm, 120 s. The limit of 5 minutes of the render step can then end the job before the third attempt. The step still fails, and the limit does not change.
- An attempt stops at its first failed chart download. A chart with three or more dependencies whose links have all expired fails. A test chart has one dependency.
- The checks of a download do not change. Each attempt is the same command.
- The `helmCharts` of a Kustomize root, which `kustomize build --enable-helm` downloads, have one attempt.

## Feasibility
Confirmed on 2026-12-01 (UTC):
- Run https://github.com/dan-petty/infra/actions/runs/46557032008: attempt 1 failed on `tempo-3.2.1.tgz` and attempt 2 on `plugin-barman-cloud-0.9.0.tgz`, each with `618 jwt:expired` in `helm dependency build`.
- The cause occurs now. At 03:39:38 github.com sent a redirect for `plugin-barman-cloud-0.9.0.tgz` with a `Date` 330 s in the past, whose token with a life of 300 s had expired. The next request, 18 s later, got a redirect that was 15 s old. At 03:42:04, five of five links that were 46 s past their expiry gave `618 jwt:expired` from the Varnish cache of the download host (`X-Cache: MISS, MISS`). At 03:45:44, ten of ten release assets that the probe had not asked for in the last 5 minutes got a link that had expired, and 5 s later each of them got a new link.
- A second probe at 03:58 UTC: after 345 s with no request from the probe, github.com sent a redirect for `argo-cd-10.20.2.tgz` whose link had expired 310 s before. The next request, 5 s later, got a new link.
- https://github.com/jdx/mise/issues/16284 reports the same cause with a reproduction: a second request gets a new link.
- `pkg/getter/httpgetter.go` of helm v4.3.2 sends one request and returns each status other than 200 as an error. helm retries no HTTP download. A chart repository that answers one download with 618 stops `helm dependency build` after one request (`tests/test-k8s-validate.sh` before this change).
- helm 4.3.2 against a chart repository on the loopback address: after a failed index download of `helm repo add`, each `helm dependency build` of a chart with a `Chart.lock` stops with `no repository definition`. A chart download that ends before its `Content-Length` fails with `unexpected EOF`, so it gets a new attempt.
- https://www.githubstatus.com listed no incident for this fault.

## Existing Tool Considered
- `helm`: `helm dependency build` has no option for a retry, v4.3.2 is the newest release, and its `main` branch has no retry of the HTTP getter. helm closed a proposed retry without a merge (https://github.com/helm/helm/pull/12976).
- `nick-fields/retry` (https://github.com/nick-fields/retry) retries a whole step. It would run each Kustomize build, lint and render again, also after a finding that cannot pass, and each caller of the reusable workflow would run one more action.

The change builds a bash function of about 20 lines and its test cases: about 20,000 tokens to build, 2,000 to keep and 3,000 to fix, and 1 hour. It deletes no code.
