## ADDED Requirements

### Requirement: Every HTTP repository of a chart
The render step of the job `Validate` SHALL run `helm repo add` once for each dependency of the chart file whose repository URL is HTTP or HTTPS, before it runs `helm dependency build` of the chart.

#### Scenario: A locked chart with two HTTP repositories
- **WHEN** `uv run devops ci test tests/test-k8s-validate.sh` runs the case `a locked chart with two HTTP repositories renders`, whose chart has a lock file and two dependencies with distinct names from two HTTP chart repositories on the loopback address, with the repository configuration and the repository cache of the test in the work folder of the test
- **THEN** the command exits 0, and the render wrote the ConfigMap of each dependency under the render folder of the case

### Requirement: One entry for each repository
The render step MUST run `helm repo add` with the name of the dependency and the URL of its repository, so the file that `HELM_REPOSITORY_CONFIG` names holds one entry for each HTTP repository of the chart file.

#### Scenario: Two dependencies, two entries
- **WHEN** `uv run devops ci test tests/test-k8s-validate.sh` runs the case `a locked chart with two HTTP repositories renders` and its render ends
- **THEN** the command exits 0, and the file that `HELM_REPOSITORY_CONFIG` names holds two entries whose URLs are the two URLs of the chart file

### Requirement: A repository that is not HTTP
The render step SHALL NOT run `helm repo add` for a dependency whose repository URL is not HTTP or HTTPS.

#### Scenario: A dependency with a file repository
- **WHEN** `uv run devops ci test tests/test-k8s-validate.sh` runs the case `a test chart renders`, whose dependency has a file repository, with an empty file that `HELM_REPOSITORY_CONFIG` names
- **THEN** the command exits 0, and the file that `HELM_REPOSITORY_CONFIG` names holds no entry

### Requirement: A repository that helm cannot add
The render step MUST stop with a non-zero exit when `helm repo add` fails on each of the three attempts, and the output of the render MUST name the chart and the URL of the repository that helm could not add.

#### Scenario: A repository that refuses the connection
- **WHEN** `uv run devops ci test tests/test-k8s-validate.sh` runs the case `an unreachable repository stops the render`, whose chart has one dependency on the unreachable repository http://localhost:1
- **THEN** the command exits 0, and its output holds the text `helm repo add failed for http://localhost:1`

### Requirement: A second render with one repository config
The render step SHALL run `helm repo add` with `--force-update` for a repository that the file that `HELM_REPOSITORY_CONFIG` names already holds with the same URL.

#### Scenario: Two renders share one configuration
- **WHEN** `uv run devops ci test tests/test-k8s-validate.sh` runs the case `a second render with one repository configuration passes`, which renders the locked chart twice with one file that `HELM_REPOSITORY_CONFIG` names
- **THEN** the command exits 0, and the file that `HELM_REPOSITORY_CONFIG` names holds two entries after the second render

## MODIFIED Requirements

### Requirement: The render makes a failed chart download again
The render step of the job `Validate` SHALL run the repository adds of a chart and `helm dependency build` of the chart up to three times when one of the two fails. It SHALL stop with a failure after the third failed attempt, and it SHALL name the chart and the number of attempts.

#### Scenario: The first download of a chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart whose chart repository on the loopback address answers the first chart download with the status 618
- **THEN** the render passes after two downloads, and its output names the failed attempt 1 of 3

#### Scenario: Each download of a chart fails
- **WHEN** `tests/test-k8s-validate.sh` renders a chart whose chart repository answers each chart download with the status 618
- **THEN** the render fails after three downloads, and its output names the chart and the 3 attempts

#### Scenario: The first index download of a locked chart fails
- **WHEN** `uv run devops ci test tests/test-k8s-validate.sh` runs the case `the render makes a failed index download of a locked chart again`, which renders a chart that holds a lock file whose chart repository answers the first download of its index with the status 618
- **THEN** the command exits 0, and the render passes after one chart download and shows the status 618 of the index
