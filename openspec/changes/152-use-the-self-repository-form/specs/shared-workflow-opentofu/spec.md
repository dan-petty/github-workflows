## MODIFIED Requirements

### Requirement: One job checks the OpenTofu code of the caller
The reusable workflow `opentofu.yml` SHALL run one job with the name `OpenTofu` on the repository of the caller. The job SHALL run `tofu fmt -check -recursive` of the input `directory`, `tflint --init` and `tflint --recursive` in that folder with the input `tflint-config`, `trivy config --severity HIGH,CRITICAL` of each example, and `tofu init -backend=false` and `tofu validate` of each example. The job SHALL fail when a step fails, and SHALL need no cloud credential of its own.

#### Scenario: A module with no finding
- **WHEN** `ci.yml` runs the job `opentofu`, which calls `$/.github/workflows/opentofu.yml` for `tests/fixtures/opentofu/`
- **THEN** the live check of the check runs of the head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives `OpenTofu run / OpenTofu` with the conclusion `success`

#### Scenario: Each step finds its defect
- **WHEN** `tests/test-opentofu-check.sh` runs `scripts/opentofu-check.sh` on copies of the fixture with a file that `tofu fmt` would change, a variable with no description, a security group that is open to the internet, and an example with a missing argument
- **THEN** the step `fmt`, `tflint`, `trivy` and `validate` each exits with a failure, and names the file, the rule, the finding or the argument

#### Scenario: A step of the job
- **WHEN** `scripts/opentofu-check.sh fmt tflint trivy validate` runs with `DIRECTORY=tf`, `EXAMPLES='tf/examples/*'`, `TFLINT_CONFIG=.tflint.hcl` and `TRIVY_IGNORE_FILE=tf/.trivyignore.yaml` in a checkout of dan-petty/infra
- **THEN** it exits 0 and runs `tofu validate` once for each of the folders of `tf/examples/`
