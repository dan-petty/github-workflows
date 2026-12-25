## ADDED Requirements

### Requirement: The message of a missing credential names its writer
When the environment `release` lacks a credential of the release App, the step `Check the credentials of the release App` SHALL fail with a message that names the command of each missing credential and no other command: `devops tf converge` for the variable, and `devops repos onboard <repository> --confirm --only 6` for the secret. The command for the variable SHALL come first, because row 6 seals the key only into an environment that the root protects.

#### Scenario: One credential is missing
- **WHEN** `tests/test-release-credentials.sh` runs the script of the step with no variable, and then with no secret
- **THEN** each run exits 1, the first message names only `devops tf converge`, and the second one names only `devops repos onboard owner/example --confirm --only 6`

#### Scenario: Both credentials are missing
- **WHEN** the test runs the script with no variable and no secret
- **THEN** it exits 1, and the message names `devops tf converge` and then `devops repos onboard owner/example --confirm --only 6`

#### Scenario: Both credentials exist
- **WHEN** the test runs the script with the variable and the secret
- **THEN** it exits 0 and names no command
