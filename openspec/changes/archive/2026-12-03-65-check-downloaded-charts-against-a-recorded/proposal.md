# Proposal: check downloaded charts against the digest of the repository index

## Why

The render step of `k8s-validate.yml` does not compare the bytes of a downloaded chart archive with a recorded digest (#65). helm 4.3.2, the newest release, does not compare the archive with the `digest` of the repository index, and the `digest` of `Chart.lock` covers only the list of dependencies. Thus a chart repository or a link that serves other bytes for the same chart name and version passes `helm lint --strict` and `helm template`.

## What Changes

- After `helm dependency build` of a chart, the render step reads `Chart.lock`. For each dependency from an HTTP repository, it reads the entry of the chart name and version in the repository index that `helm repo add` fetched, and runs `sha256sum --check --strict` on the archive against the digest of the entry.
- A chart archive with other bytes than its digest stops the render with exit 1. The output of `sha256sum` names the archive with `FAILED`.
- An index entry with no digest gets a note that names the repository, the chart and its version, and the render continues.
- A dependency from a `file://` or an `oci://` repository has no index, so it gets no check and no note.
- `tests/test-k8s-validate.sh` holds the cases of a chart that agrees with its index, a chart with other bytes, and an index entry with no digest.
- `README.md`, "k8s-validate.yml", states the check.
- The change carries a spec delta of the capability `shared-workflow-k8s-validate`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-k8s-validate`: The render checks each downloaded chart against its index digest, A chart with other bytes stops the render, An index entry with no digest gets a note.

## Impact

- Code: `scripts/k8s-validate.sh`.
- Tests: `tests/test-k8s-validate.sh`.
- Documents: `README.md`.
- A caller whose chart repository serves other bytes than its index digest now fails the job `Validate`. A caller with a correct repository sees one more line for each chart in the log.
- The change fits one pull request. It goes with #66 in one pull request: both change the function `dependency_build` of `scripts/k8s-validate.sh` and `tests/test-k8s-validate.sh`, and the check reads the index of each repository that the loop of #66 adds.

## Feasibility

- helm 4.3.2 (`helm version --short`: `v4.3.2+g8346aaa`) is the newest release on 2026-12-03, and helm/helm#32686 (check against the index digest) and helm/helm#32243 (archive digests in `Chart.lock`) are open and not merged (GitHub API, 2026-12-03).
- On the base script, the render of the case `a chart with other bytes than the digest of its index stops the render` exits 0, so the case fails. That confirms the premise.
- helm 4.3.2 writes the downloaded archive under the last part of the path of its URL: an index entry with the URL `<repository>/pkg/other-name.tgz` gives the file `charts/other-name.tgz` (scratch run of 2026-12-03).
- `helm repo add <name> <url>` writes the index to `<HELM_REPOSITORY_CACHE>/<name>-index.yaml`, and `helm env HELM_REPOSITORY_CACHE` prints that folder (scratch run of 2026-12-03).
- `helm dependency build` of a chart with no `Chart.lock` writes one, so each chart with a dependency has a `Chart.lock` after the build.

## Existing Tool Considered

GNU coreutils `sha256sum` (GPL-3.0, maintained) computes the SHA-256 of the archive and compares it with a checksum line (`--check --strict`). No open tool reads a Helm repository index to select the entry of a dependency, and helm itself does not do the check until helm/helm#32686 is in a release. The change writes about 30 lines of bash in `scripts/k8s-validate.sh`, which read the index with `yq` and write one checksum line for each archive: about 15 000 tokens and 1 hour to write and test, and about 1 000 tokens a year to keep. When a helm release does the check, the function `check_digests` goes. The change deletes no code.
