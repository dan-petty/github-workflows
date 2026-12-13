# Tasks

## 1. Skip the data folder in the guard

Kind: behavior. Changes: `tests/test-private-data-scan.sh`, `.gitleaks.toml`.

- [x] 1.1 In `tests/test-private-data-scan.sh`, add the 3 cases `data-folder`, `data-folder-control` and `data-folder-nested` before the last two lines. The case `data-folder` fails before 1.2.
  - Verification: `$ tests/test-private-data-scan.sh` prints a `FAIL data-folder` line before 1.2 and exits 1
- [x] 1.2 In `.gitleaks.toml`, add the `[[allowlists]]` entry with the path `^\.data/`.
  - Verification: `$ tests/test-private-data-scan.sh` prints `71 of 71 cases passed` and exits 0
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0

## 2. Ignore the folder and document it

Kind: documents. Changes: `.gitignore`, `README.md`.

- [x] 2.1 Add the line `.data/` to `.gitignore`.
  - Verification: `$ mkdir -p .data/cache/llm && echo x > .data/cache/llm/example.json && git status --short | grep -c '\.data'; rm -r .data` prints `0`
- [x] 2.2 In `README.md`, section "Private-data guard", name the two skipped folders.
  - Verification: `$ grep -n 'which holds the cache of devops-cli' README.md` prints 1 line

## Criteria

- `git status --short` lists no file of `.data/` in a checkout that holds the folder.
- The command of the job "Private-data guard / Scan", `scripts/private-data-scan.sh dir .`, exits 0 in that checkout.
