## ADDED Requirements

### Requirement: Pull request scans the new commits for secrets
The reusable workflow `private-data.yml` SHALL scan the commits from the base branch to the head with `scripts/private-data-scan.sh git --log-opts=<base>..<head>` in a run for a pull request, because a hook that reads only staged changes finds nothing in a pull request run. The job SHALL fetch the history that the range needs, and SHALL fail on a finding.

#### Scenario: A secret in an earlier commit of the range
- **WHEN** `tests/test-private-data-scan.sh` runs `scripts/private-data-scan.sh git --log-opts=<base>..<head>` on a repository whose first new commit adds a private address and whose last commit removes it
- **THEN** the case reports a finding

#### Scenario: A range with no finding
- **WHEN** `tests/test-private-data-scan.sh` runs the same command on a range of clean commits
- **THEN** the case reports no finding

#### Scenario: A secret in a new commit fails the pull request check
- **WHEN** a live check adds a test secret in a commit of a pull request of a rendered template repository
- **THEN** the job `private-data` fails and names the secret
