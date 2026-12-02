## MODIFIED Requirements

### Requirement: One job scans the files of the caller
The reusable workflow `private-data.yml` SHALL run one job with the name `Scan` on the repository of the caller, in a container with the devtools image. The job SHALL run `scripts/private-data-scan.sh dir .` of the commit of the workflow with the shared rules of `.gitleaks.toml` of that commit and the gitleaks of the image. The job SHALL fail on a finding, and SHALL ask for the permission `contents: read` only.

#### Scenario: A repository with no finding
- **WHEN** a pull request of this repository runs the job `private-data` of `ci.yml`, which calls `./.github/workflows/private-data.yml`
- **THEN** the live check of the check runs of the head commit gives `Private-data guard / Scan` with the conclusion `success`

#### Scenario: The checkout of the guard
- **WHEN** `tests/test-private-data-scan.sh` scans a folder whose `.workflow-source` holds a private address
- **THEN** the case reports no finding
