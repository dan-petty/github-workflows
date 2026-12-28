# Proposal: #354

## Why

The step `Run kubeconform` of `k8s-validate.yml` downloads its schemas at check time from `raw.githubusercontent.com`, from branches that move (#354). That host answers 503 for a file that its edge does not hold, and then a correct pull request fails. The cache of #320 is empty at the start of each ISO week, so each Monday all schemas must come from that host.

## What Changes

- `scripts/k8s-validate.sh` reads the schemas from `/usr/local/share/kubeconform` of the devtools image, or from the folder `KUBECONFORM_SCHEMAS`. The step uses no network, and stops with a clear error when the folder does not exist.
- The job `Validate` has no schema cache: four steps, `KUBECONFORM_CACHE`, the location template and the list of API groups go away, with their tests.
- The devtools image moves to 1.20.0, the first release that holds the folder.
- No input, permission or check name changes.

## Capabilities

- Modified: `shared-workflow-k8s-validate`

## Impact

- The change fits one pull request. Outside `openspec/` it removes more lines than it adds.
- A caller with `container: true` gets the schemas with the pin of this workflow. Its next update needs no change.
- A caller with `container: false` must first move its runner to an image that holds the folder. Before that, the step fails with the name of the folder.
- The schema of a new custom resource comes with an update of the image, and not with the next empty cache.
- A `CustomResourceDefinition` is now checked strictly: an unknown field below `metadata` or `spec` fails. Before, the step accepted it, because the only schema with no strict form was that of this kind. An unknown field at the top level still passes.

## Feasibility

- kubeconform v0.8.0 reads a local folder: its README names "remote, or local schemas locations, enabling validating Kubernetes custom resources (CRDs) and offline validation capabilities".
- dan-petty/devtools#602 puts the folder into the image, with both sources at a pinned commit.
- With that folder and a proxy that refuses each connection, the step finds 997 of 997 rendered resources of four repositories valid. The largest set (745) takes 1.2 s.
- One private caller had 29 failures in 234 runs of the step from 2026-12-25 to 2026-12-28. All 93 errors were refused downloads.

## Existing Tool Considered

kubeconform reads local schemas, so the change adds no code of its own. It deletes the cache steps and the location template of #320.
