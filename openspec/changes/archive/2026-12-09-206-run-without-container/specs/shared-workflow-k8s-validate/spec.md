## MODIFIED Requirements

### Requirement: Each job runs in the devtools image
The jobs `Validate` and `Repository checks` SHALL run in a container with the devtools image when the input `container` is true, which is the default, and SHALL run on the runner with no container when it is false. They SHALL name the image as a tag with its digest in the string of `container:`, and SHALL call the tools from `PATH`. The jobs SHALL install no package and run no mise.

#### Scenario: The jobs of the fixtures
- **WHEN** `ci.yml` runs the jobs `k8s-validate` and `k8s-repository-checks` on this repository
- **THEN** the live check of the check runs of the head commit gives `K8s run / Validate` and `K8s repository checks / Repository checks` with the conclusion `success`
