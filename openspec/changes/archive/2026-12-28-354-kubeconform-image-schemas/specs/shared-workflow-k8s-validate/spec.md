## ADDED Requirements

### Requirement: The step kubeconform uses no network
The step `kubeconform` of `scripts/k8s-validate.sh` SHALL read each schema from the folder `KUBECONFORM_SCHEMAS`, or from `/usr/local/share/kubeconform` when that variable is empty, and SHALL send no request. This SHALL hold for a built-in kind, a custom resource and a `CustomResourceDefinition`. It SHALL look for the schema of the full API group before a built-in schema. It SHALL refuse a field that a schema does not know, and a key that an object has two times.

#### Scenario: The network is blocked
- **WHEN** `tests/test-k8s-validate.sh` runs the step on a `ConfigMap`, a `RecurringJob` of `longhorn.io/v1beta2` and a `CustomResourceDefinition`, with a proxy that refuses each connection
- **THEN** the step exits 0, and its summary says `Valid: 3, Invalid: 0, Errors: 0, Skipped: 0`

#### Scenario: A custom resource with the name of a built-in schema
- **WHEN** `tests/test-k8s-validate.sh` adds a `PodGroup` of `scheduling.volcano.sh/v1beta1` and runs the step with the same proxy
- **THEN** the step exits 0

#### Scenario: An unknown field and a duplicate key
- **WHEN** `tests/test-k8s-validate.sh` adds the field `dat` to the `ConfigMap` and a second key `kind` to the `RecurringJob`, and runs the step with the same proxy
- **THEN** the step exits 1, and its output says `additional properties 'dat' not allowed` and `key "kind" already set in map`

### Requirement: A schema folder that does not exist stops the step
The step `kubeconform` SHALL exit with an error that names the schema folder when the folder does not exist and the render has a manifest.

#### Scenario: An image with no schemas
- **WHEN** `tests/test-k8s-validate.sh` runs the step with `KUBECONFORM_SCHEMAS` set to a folder that does not exist
- **THEN** the step exits 1, and its output says `The schema folder <folder> does not exist`

## MODIFIED Requirements

### Requirement: A resource with no schema fails the step
The step `kubeconform` SHALL exit with an error when the schema folder holds no schema of a rendered resource.

#### Scenario: One resource has no schema
- **WHEN** `tests/test-k8s-validate.sh` adds a `Widget` of `example.com/v1` to three resources with a schema, and runs the step
- **THEN** the step exits 1, and its output says `could not find schema for Widget`

#### Scenario: The host refuses one schema
- **WHEN** the same run has a proxy that refuses each connection
- **THEN** the output names no refused connection, and the other 3 resources are valid

## REMOVED Requirements

### Requirement: The step kubeconform keeps its schemas in a cache folder
**Reason**: The step downloads no schema, so it keeps none.
**Migration**: `KUBECONFORM_SCHEMAS` names a folder that holds the schemas.

### Requirement: A run with a full cache downloads no schema
**Reason**: No run downloads a schema.
**Migration**: None.

### Requirement: The job Validate keeps the schemas between runs for one week at most
**Reason**: The schemas come with the devtools image at a pinned digest.
**Migration**: None. GitHub deletes a cache that no run reads after 7 days.
