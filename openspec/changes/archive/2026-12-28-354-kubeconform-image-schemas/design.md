# Design

## Decisions

- **The folder comes with the image.** Each job of `k8s-validate.yml` already runs in the devtools image at a pinned digest, so one digest gives one result, and the check needs no download step.
- **Two locations, one for each folder.** `kubernetes/` has one file for each kind and API version, and `crds/` one folder for each API group. kubeconform tries the locations in turn, and a local file that does not exist costs no request.
- **`crds/` comes first.** kubeconform puts only the first label of the API group into the name of a built-in schema. So `PodGroup` of `scheduling.volcano.sh/v1beta1` also finds `podgroup-scheduling-v1beta1.json`, the schema of `scheduling.k8s.io`, and a valid object fails. The deleted list of API groups selected the schema by the full group. The order of the locations does the same with no list: a folder of `crds/` has the name of the full group, and no folder has the name of a built-in group (693 folders and 26 groups compared).
- **A folder that does not exist is an error of its own.** kubeconform would say `could not find schema` for each resource, and hide that the image is too old.
- **`KUBECONFORM_SCHEMAS`** is a variable of the script and no input of the workflow. It serves a local run and the test.

## Rejected alternatives

- **The cache with a longer life.** The CRD schemas come from a branch, so an old cache hides a change, and a first run still needs the host.
- **More retries.** A retry of one minute did not help on 2026-12-27: 7 of 7 requests in 62 s got 503.
- **A raw URL with a pinned commit.** The edge of the host holds almost no such file: 32 of 60 requests got 503.
- **Git or a release asset at check time.** Each run then needs the network and 8 to 20 s, and a schema update makes a release of this repository.
- **The raw host as a second location after the folder.** A kind with no schema would again need the network, and a refused request would hide the missing schema.
