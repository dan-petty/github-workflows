## MODIFIED Requirements

### Requirement: The job runs in the devtools image
`opentofu.yml` SHALL declare the `boolean` input `container`, `true` by default. The job `OpenTofu` SHALL run in a container with the devtools image when the input is true, and SHALL run on the runner with no container when it is false. It SHALL name the image as a tag with its digest in the string of `container:`, and SHALL call OpenTofu, tflint and trivy from `PATH`. The job SHALL install no package and run no mise.

#### Scenario: The fixture
- **WHEN** `ci.yml` runs the job `opentofu` on the fixture `tests/fixtures/opentofu/` with no input `container`
- **THEN** the live check of the check runs of the head commit gives `OpenTofu run / OpenTofu` with the conclusion `success`, and its job has the step `Initialize containers`

#### Scenario: A runner with no Docker
- **WHEN** a caller passes `container: false` and, in `runs-on`, the name of its runner scale set, whose pods run the devtools image with no Docker
- **THEN** the live check of the job, `GET /repos/<owner>/<repo>/actions/runs/<run-id>/jobs`, gives the conclusion `success` and shows no step `Initialize containers`
