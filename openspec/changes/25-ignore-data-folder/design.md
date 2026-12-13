# Design

## Context

- `.gitleaks.toml` holds one path allowlist, `^\.workflow-source/`, for the checkout of the guard. gitleaks matches the paths relative to the folder of the run, so a root folder needs the anchor `^`.
- `tests/test-private-data-scan.sh` has the helpers `caller_file` and `expect_caller`. They write a file in a folder and scan it with `dir .` from its root, as the job of `private-data.yml` does.

## Decisions

- **Skip the folder with a second `[[allowlists]]` entry of paths.** It is the native gitleaks key, it needs no script code, and it reaches each caller with one release. A second entry keeps the description of each folder apart.
- **Anchor the path at the root: `^\.data/`.** devops-cli writes `.data/` at the root of the repository only. A `.data` folder in a sub-folder stays scanned, and the case `data-folder-nested` shows it.
- **Use the helpers `caller_file` and `expect_caller`.** The helper `expect` scans an absolute folder path, so a root anchor cannot match there.
- **Build each private value at run time** with `ip` and `printf`, as the present cases do, so the guard of this repository admits the test file.
- **Document the skip in README, "Private-data guard".** That section lists each allowlist entry.

## Rejected alternatives

- **A `.gitleaksignore` file.** It lists fingerprints of findings, one for each file, and a new cache file has a new fingerprint. It cannot skip a folder.
- **A script option that reads `.gitignore`.** gitleaks has no such option. The script would need code to list ignored files, which costs more than 4 lines of config. `git ls-files` would also skip a new file that is not yet added, which the guard must read.
- **Only the `.gitignore` line.** The local guard command still fails, because gitleaks does not read `.gitignore`. The command of the issue's evidence (`scripts/private-data-scan.sh dir .`) fails on the cache file.
