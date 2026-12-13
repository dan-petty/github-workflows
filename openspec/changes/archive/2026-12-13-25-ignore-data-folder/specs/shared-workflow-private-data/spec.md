## ADDED Requirements

### Requirement: The data folder of devops-cli is skipped

The shared rules SHALL skip each file under `.data/` at the root of the scanned folder, because a command of devops-cli writes its cache there and `.gitignore` lists the folder. The shared rules SHALL keep scanning the same value in each other folder, also in a `.data` folder below the root. `.gitignore` of this repository SHALL list `.data/`.

#### Scenario: A cache file with a refused value

- **WHEN** `tests/test-private-data-scan.sh` runs its case `data-folder`, which writes a private address and a token in files under `.data/` and scans the folder with `dir .`
- **THEN** the case gets the exit code 0

#### Scenario: The same value in another folder

- **WHEN** `tests/test-private-data-scan.sh` runs its cases `data-folder-control` and `data-folder-nested`, which write the same address in `cache/llm/` and in `src/.data/`
- **THEN** each case gets the exit code 1

#### Scenario: A checkout that holds the data folder

- **WHEN** a person writes `.data/cache/llm/example.json` in a clone and runs `git status --short`
- **THEN** the output lists no path under `.data/`
