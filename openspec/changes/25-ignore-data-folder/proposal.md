# Proposal

## Why

Issue #25: a devops-cli command that runs in a checkout of this repository writes its data folder `.data/` at the root of the checkout. `.gitignore` does not list the folder, so `git add --all` can stage its files. The local guard command `scripts/private-data-scan.sh dir .` reads the folder and fails on a cache file of `.data/cache/llm/` with the rule `generic-api-key`. CI uses a new checkout, so CI is not affected.

## What Changes

- `.gitignore`: add the line `.data/`.
- `.gitleaks.toml`: add one path allowlist, `^\.data/`, next to the allowlist of `^\.workflow-source/`. gitleaks does not read `.gitignore`, so the ignore line alone does not keep the guard out of the folder.
- `tests/test-private-data-scan.sh`: add 3 cases. A private address and a token in `.data/` pass. The same address in `cache/llm/` and in `src/.data/` fails, so the allowlist skips the root folder only.
- `README.md`, section "Private-data guard": name the two skipped folders.
- The change has a spec delta: the guard admits files that it refuses today, which a consumer observes. The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-private-data`: the delta adds the requirement `The data folder of devops-cli is skipped`. No existing requirement changes.

## Impact

- Each caller of `private-data.yml` and of the hook `private-data-guard` skips `.data/` at its root with the next release, because the rules of the pinned tag apply (README.md, "Pin a release"). The change is not breaking: no input, secret or workflow name changes. Its type is `chore`.
- A file under `.data/` that someone commits is not scanned. `.gitignore` keeps the folder out of `git add`, and the folder holds cache files only.

## Feasibility

Confirmed on 2026-12-13 on `origin/main` (6dc3491) with gitleaks from the devtools image.

- `cat .gitignore` prints the comment and `.terraform/` only, so `.data/` is not ignored. `grep -n '\.data' .gitleaks.toml` prints nothing.
- The issue text says that `.gitignore` holds `.venv/`. That detail is old. The missing `.data/` line is real.
- `git ls-files | grep -c '^\.data'` prints 0, and `devops gh pr list -R dan-petty/github-workflows -s open --search 25` finds no open pull request.
- gitleaks `dir` scans each file of a folder and does not read `.gitignore`. A path allowlist of the config is the native way to skip a folder.
- Before the change, the 3 new cases of the test fail: the case `data-folder` gets the exit code 1 in place of 0. After it, the script prints `71 of 71 cases passed`.

## Existing Tool Considered

gitleaks (https://github.com/gitleaks/gitleaks), MIT, which the guard already runs. Its config key `[[allowlists]] paths` skips a path. git covers the ignore line. The change builds no code and deletes no code: 1 line of `.gitignore`, 4 lines of `.gitleaks.toml`, 11 lines of test and 3 lines of README.
