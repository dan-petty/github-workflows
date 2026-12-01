## ADDED Requirements

### Requirement: The render makes a failed chart download again
The render step of the job `Validate` SHALL run `helm repo add`, for an HTTP repository of the first dependency of a chart, and `helm dependency build` of the chart up to three times when one of the two fails. It SHALL stop with a failure after the third failed attempt, and it SHALL name the chart and the number of attempts.

#### Scenario: The first download of a chart fails
- **WHEN** `mise exec -- tests/test-k8s-validate.sh` renders a chart whose chart repository on the loopback address answers the first chart download with the status 618
- **THEN** the render passes after two downloads, and its output names the failed attempt 1 of 3

#### Scenario: Each download of a chart fails
- **WHEN** `mise exec -- tests/test-k8s-validate.sh` renders a chart whose chart repository answers each chart download with the status 618
- **THEN** the render fails after three downloads, and its output names the chart and the 3 attempts

#### Scenario: The first index download of a locked chart fails
- **WHEN** `mise exec -- tests/test-k8s-validate.sh` renders a chart with a `Chart.lock` whose chart repository answers the first download of its index with the status 618
- **THEN** the render passes after one chart download, and its output shows the status 618 of the index
