## REMOVED Requirements

### Requirement: The tools have the versions of the caller
**Reason**: The job runs in the devtools image, so OpenTofu, tflint and trivy have the versions of the image tag of the workflow.
**Migration**: A caller removes `opentofu`, `tflint` and `trivy` from the `mise.toml` and `mise.lock` that served this workflow.

## ADDED Requirements

### Requirement: The job runs in the devtools image
The job `OpenTofu` SHALL run in a container with the devtools image, named as a tag with its digest in `container: image:`, and SHALL call OpenTofu, tflint and trivy from `PATH`. The job SHALL install no package and run no mise.

#### Scenario: The fixture
- **WHEN** `ci.yml` runs the job `opentofu` on the fixture `tests/fixtures/opentofu/`
- **THEN** the live check of the check runs of the head commit gives `OpenTofu run / OpenTofu` with the conclusion `success`
