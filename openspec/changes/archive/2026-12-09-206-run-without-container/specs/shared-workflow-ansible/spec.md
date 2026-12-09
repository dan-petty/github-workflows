## MODIFIED Requirements

### Requirement: The job runs in the devtools image
The job `Ansible` SHALL run in a container with the devtools image when the input `container` is true, which is the default, and SHALL run on the runner with no container when it is false. It SHALL name the image as a tag with its digest in the string of `container:`, and SHALL call ansible-lint, ansible-galaxy and make from `PATH`. The job SHALL install no package, except the collections of `requirements-file`, and run no mise or uv.

#### Scenario: A project that passes
- **WHEN** a pull request of this repository runs the jobs `ansible` and `ansible-targets` of `ci.yml`
- **THEN** the live check of the check runs of the head commit gives `Ansible / Ansible` and `Ansible targets / Ansible` with the conclusion `success`
