## ADDED Requirements

### Requirement: The step trivy reads no ignore file of the caller root
The step `trivy` of `scripts/k8s-validate.sh` MUST run `trivy config` in the work folder of the run, which holds no file of the caller, and MUST give the rendered folder and the file of the input `trivy-ignorefile` as absolute paths. Trivy MUST read no default `.trivyignore` of the caller root.

#### Scenario: A caller root .trivyignore hides no finding
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` from a folder that holds a `.trivyignore` with the ID of a finding of the rendered object, with an empty `TRIVY_IGNORE_FILE`
- **THEN** The case prints `ok   trivy: a caller root .trivyignore hides no finding`, and the step exits 1

#### Scenario: A relative input path applies the ignore file
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` from the folder that holds the `.trivyignore`, with `TRIVY_IGNORE_FILE` set to the relative path of the ignore file of the cases
- **THEN** The case prints `ok   trivy: a relative ignore file path applies`, and the step exits 0

### Requirement: The step trivy notes a caller root ignore file
The step `trivy` of `scripts/k8s-validate.sh` MUST write the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.` when the caller root holds a `.trivyignore` and the input `trivy-ignorefile` is empty.

#### Scenario: The note names the file and the input
- **WHEN** The command `bash tests/test-k8s-validate-trivy.sh` runs in the devtools image, and its case runs the step `trivy` from a folder that holds a `.trivyignore`, with an empty `TRIVY_IGNORE_FILE`
- **THEN** The case prints `ok   trivy: a caller root .trivyignore gets a note`, and the output holds the note `The step reads no .trivyignore of the caller root. Pass the input trivy-ignorefile.`
