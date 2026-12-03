# Design

## Decisions

- **Compare with the digest of the repository index, with `sha256sum --check --strict`.**: The index records the SHA-256 of each archive, `helm repo add` already fetches it, and the check needs no new input.
- **Read the index that `helm repo add` wrote to `HELM_REPOSITORY_CACHE`, under the name of the dependency.**: The loop of #66 adds each HTTP repository under the name of its dependency, so the index of each dependency is `<cache>/<name>-index.yaml`.
- **Read the chart name, the version and the repository of each dependency from `Chart.lock`.**: The chart file can give a version range, and the lock gives the version that helm downloaded.
- **Take the file name of the archive from the last part of the first URL of the entry, with no query.**: helm 4.3.2 writes the archive under that name (scratch run with the URL `pkg/other-name.tgz`).
- **Run the check in the render step, after `helm dependency build`, and outside the three attempts.**: Other bytes are not a fault that a new download repairs, so the render stops at once.
- **Write a note for an index entry with no digest, and no note for a `file://` or an `oci://` dependency.**: A `file://` dependency has no download, and an `oci://` dependency has no index, so a note would name a check that cannot exist.

## Rejected alternatives

- **`helm dependency build --verify`.**: It accepts a chart with no provenance file, with a warning only (issue #65).
- **Wait for helm/helm#32686.**: The pull request is open on 2026-12-03, and the render needs the check now.
- **A checksum file that the caller records.**: It repeats the digest of the index, and each version change makes it stale.
- **The digest of `Chart.lock`.**: It covers the list of dependencies and holds no digest of an archive (issue #65).
- **A new step `digests` of the script.**: The step needs the index cache of the render step, and a caller would have to call it. A function of the render step needs no new step name and no new workflow input.
- **A note for each dependency that is not from an HTTP repository.**: The test chart of each consumer has such a dependency, so the note would be in each run and name no fault.
