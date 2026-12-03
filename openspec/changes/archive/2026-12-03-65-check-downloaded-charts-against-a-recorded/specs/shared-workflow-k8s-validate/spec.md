## ADDED Requirements

### Requirement: The render checks each downloaded chart against its index digest
The render step of the job `Validate` SHALL compare each chart archive that `helm dependency build` downloaded from an HTTP repository with the SHA-256 digest of the entry of its chart name and version in the repository index, with `sha256sum --check --strict`.

#### Scenario: A chart that agrees with its index
- **WHEN** `tests/test-k8s-validate.sh` runs the case `the render makes a failed chart download again`
- **THEN** the command exits 0, and the output of the render names the archive of the chart with `OK`

### Requirement: A chart with other bytes stops the render
The render step MUST stop with a non-zero exit when the SHA-256 of a downloaded chart archive differs from the digest of its index entry.

#### Scenario: An archive with other bytes than its index digest
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a chart with other bytes than the digest of its index stops the render`, whose repository serves an archive that the test packaged again after it wrote the index
- **THEN** the command exits 0, and the case asserts that the render exits 1 and names the archive with `FAILED`

### Requirement: An index entry with no digest gets a note
The render step SHALL write a note that names the repository, the chart and its version when the index entry of a dependency holds no digest, and SHALL continue the render.

#### Scenario: An index with no digest
- **WHEN** `tests/test-k8s-validate.sh` runs the case `a chart whose index entry has no digest renders`
- **THEN** the command exits 0, and the case asserts that the render exits 0 and writes the note
