# shared-workflow-generated-files Specification

## Purpose

The reusable workflow `generated-files.yml` builds the files of a folder with a make target of the caller and commits them to a pull request, and keeps the token of the commit away from the code that the build runs.

## Requirements

### Requirement: The build has no secret and the commit runs no build
`.github/workflows/generated-files.yml` SHALL be a `workflow_call` workflow with top-level `permissions: {}`. Its job `build` SHALL run `make` with `inputs.build-target`, SHALL read no secret and SHALL keep no token in its checkout. Its job `commit` SHALL take the files from the artifact of `build`, SHALL be the one place that reads `APP_PRIVATE_KEY`, and SHALL run no build tool. Each job SHALL have the permission `contents: read` only.

#### Scenario: The trust limit holds
- **WHEN** `tests/test-generated-files.sh` reads the steps of the two jobs
- **THEN** the job `build` has no line that reads a secret or a token, the job `commit` has no step that runs a build tool, and one value of the whole file reads the App key

#### Scenario: The linters accept the workflow
- **WHEN** `actionlint`, `zizmor --offline .github/` and `yamllint --strict` run
- **THEN** each command exits 0

### Requirement: The commit holds the build of the folder
The job `commit` SHALL replace each entry of `inputs.path` with the files of the artifact, also a file that `.gitignore` matches, SHALL stage no other path, and SHALL push one commit to the head branch of the pull request without force. It SHALL make no commit when the folder is the build already. The author and the committer SHALL be the bot user of the App.

#### Scenario: The build changes a file and writes one file less
- **WHEN** `tests/test-generated-files.sh` runs the scripts of the job `commit` with a changed file, a missing file, a new file that `.gitignore` matches and a change outside the folder
- **THEN** the remote branch gets one commit that changes the first file, deletes the second file and adds the third file, with the email `<ID>+<slug>[bot]@users.noreply.github.com`

#### Scenario: The folder is the build
- **WHEN** `tests/test-generated-files.sh` runs the scripts again on the new head with the same files
- **THEN** the remote branch does not move

#### Scenario: The build gives other files for the same commit
- **WHEN** `tests/test-generated-files.sh` runs the scripts with another file, and the head is the commit of the workflow
- **THEN** the step exits 1 with the error `Build is not reproducible`, and the remote branch does not move

#### Scenario: The branch moved during the run
- **WHEN** `tests/test-generated-files.sh` runs the scripts after another commit reached the remote branch
- **THEN** the step fails and the remote branch keeps the other commit

### Requirement: The artifact holds no repository
The job `commit` SHALL fail before `git` reads the folder when the artifact holds an entry `.git` at any depth, in any case. It SHALL stage the files before it mints the token, and SHALL mint no token when nothing changed.

#### Scenario: The package code puts a repository into the folder
- **WHEN** `tests/test-generated-files.sh` puts a nested repository, whose config names a program, or a file `.git` into the folder and runs the scripts of the job `commit`
- **THEN** the step `stage` exits 1, the program does not run, and the remote branch does not move

#### Scenario: The order of the steps
- **WHEN** `tests/test-generated-files.sh` reads the steps of the job `commit`
- **THEN** the step `stage` comes before the step `app`, and the steps `app` and `commit` run only when `stage` found a change

### Requirement: The token leaves no trace
The job `commit` SHALL give the token to one `git` call only. It SHALL write the token in no remote URL, in no file of `.git` and in no log line, and SHALL mask its encoded value.

#### Scenario: A push with the token
- **WHEN** `tests/test-generated-files.sh` runs the step `commit` with a known token
- **THEN** no file of `.git` and no log line holds the token or its encoded value, except the line `::add-mask::`

### Requirement: The path is a folder of the repository
The job `build` SHALL fail before the build when the event has no pull request, or when `inputs.path` is empty, absolute, a symbolic link, the root of the repository, a part of `.git`, no folder, or has a part `.` or `..` or a character of a pattern. The job `commit` SHALL start only after the job `build` succeeds.

#### Scenario: A wrong path
- **WHEN** `tests/test-generated-files.sh` runs the step `check` with each of these values
- **THEN** the step exits 1 and the log holds the error `Wrong path`

### Requirement: The caller selects the runner and the container
The workflow SHALL declare the `string` input `runs-on` and the `boolean` input `container` with the default `true`, as `k8s-validate.yml` does.

#### Scenario: The test of the inputs
- **WHEN** `tests/test-container-input.sh` and `tests/test-generated-files.sh` run
- **THEN** each test exits 0
