## ADDED Requirements

### Requirement: The release workflow turns usage reports off
The reusable workflow `release.yml` SHALL set the environment variable `DO_NOT_TRACK` to `1` for each of its jobs.

#### Scenario: The workflow sets the variable
- **WHEN** `mise exec -- yq '.env.DO_NOT_TRACK' .github/workflows/release.yml` runs in the repository
- **THEN** it prints `1`
