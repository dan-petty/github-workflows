# Design

## Context

- The guard runs one rule set for each caller: `private-data.yml` and the hook `private-data-guard` run `scripts/private-data-scan.sh`, which runs gitleaks with `.gitleaks.toml` of the checkout of the script (`scripts/private-data-scan.sh:22-27`). The hook sets no `GITLEAKS_CONFIG` (`.pre-commit-hooks.yaml:8-11`), so a caller cannot change the rules of the hook.
- `.gitleaks.toml` holds one rule for a name of a local network (lines 60-68), with the regex and the `cluster.local` allowlist. The rule takes the name in its group 1, and an allowlist of the rule compares that value.
- gitleaks 8.30.1 is the version of this environment (`gitleaks version`) and the version that the issue measured, and the workflow runs the gitleaks of the devtools image tag of its own commit. A rule takes the fields `id`, `description`, `regex`, `secretGroup`, `path` and `allowlists`, and an allowlist of a rule takes `paths` regexes since v8.21.0.
- `tests/test-private-data-scan.sh` runs `scripts/private-data-scan.sh dir <folder>` on a folder that holds one file, and compares the exit code: 1 for a finding, 0 for none. The helper `expect` writes `file.txt` (line 34), and the script builds each refused value at run time, so the guard of this repository admits the script itself.
- README, section "Private-data guard" (lines 780-796), is the one place that states which rules the guard runs.

## Goals / Non-Goals

**Goals:**

- The guard refuses a host name of a local network in a source code file when it is in a string, a URL or an address, and admits an attribute access of the same shape.
- The guard keeps each present case, each present rule and each present allowlist entry, and the text files keep the full rule.
- One place holds the file pattern of the source code files, and a test holds each form of the issue.

**Non-Goals:**

- No rule for a name that a source code file holds in a comment or a docstring with no anchor: gitleaks has no way to tell a host name from a comment, and the limit is documented.
- No change of `scripts/private-data-scan.sh`, of `private-data.yml`, of `.pre-commit-hooks.yaml` or of the workflow of this repository.
- No change of the rule `private-domain`, of the address rules, of the device path rule, or of the top-level allowlist of `.gitleaks.toml`.
- No allowlist of a source code file for the rule `local-network-name` in a caller config: the hook reads no config of the caller.

## Decisions

- **A rule `path` on the new rule and a rule allowlist `paths` on the text rule, both with `(?i)\.(?:py|pyi|js|jsx|mjs|cjs|ts|tsx|go|rs|rb|java|kt|cs|php|swift)$`.** These are the two native fields of gitleaks for the job: `path` limits a rule to the matching files, and an allowlist of a rule skips the matching files for that rule only. The prototype of the change, on gitleaks 8.30.1, printed `60 of 60 cases passed` and `scripts/private-data-scan.sh dir .` printed `no leaks found`; a report of `--report-format json` named `local-network-name-code` for a `.py` file and `local-network-name` for a `file.txt`.
- **The case-insensitive flag `(?i)` on the pattern of the files.** The rule is case-insensitive, so a file named `FILE.PY` holds the same false positive as `file.py`, and gitleaks compares the pattern of a path with the path as it is. The prototype holds the flag, and no test case needs a `.PY` file.
- **The code rule matches a name only after `(?:["']|//|@)`.** A host name in a string, a URL (`//` of the scheme) or an address (`@`) keeps a character directly before it, and an attribute access does not. The prototype gave the exit code 1 for the 4 refused forms of the issue and the exit code 0 for the 5 attribute forms.
- **Keep the regex body and the `cluster.local` allowlist of `local-network-name` in `local-network-name-code`, and add only the anchor.** The body of the text rule states the name that ends in `.lan` or `.local` with its boundary, and the issue asks for the same pattern. The case `code-cluster-local` holds the copied allowlist, and the prototype gave it the exit code 0.
- **An optional 5th argument of `expect` for the file name, `file.txt` when a call names none.** One helper keeps one path of the exit-code check, and the 48 present calls change no text. The alternative, a second helper `expect_code`, copies the body of `expect` and the two paths can drift apart.
- **A variable `upper_local=LOCAL` beside `dev`, `lan` and `local_tld`, and each new value built from a variable.** The guard of this repository scans `tests/test-private-data-scan.sh` itself, and the rule `local-network-name` scans a `.sh` file, so a literal host name of a local network in a case would fail the check `Private-data guard / Scan` of this repository. The prototype with the literal forms failed the guard on the script, and the run-time forms passed it.
- **One `expect_log` case on the rule name, with the text `local-network-name-code`.** It proves that the code rule, and not the text rule, refuses the value of the case `code-local-in-string`. The text of the case is the rule name, not the padding of the `RuleID:` line of the log, so a later gitleaks that moves the padding keeps the case.
- **The new cases in the block of `local-network-name`, named `code-*`.** The script groups its cases by rule, and a name with the prefix of the rule keeps the group readable.
- **One paragraph of README, "Private-data guard", after the list of the rules.** The section names each rule and its allowlist entries, so a rule without its limit would leave a person with a wrong idea of the guard. The paragraph names the rule, the file pattern, the anchor and the limit.

## Risks / Trade-offs

- [A host name in a comment or a docstring of a source code file with no quote, `//` or `@` before it passes] → README states the limit, the case `code-comment` holds the behavior, and a review reads a new host name of a comment or a docstring of a source file. The issue accepts this limit: its prototype dropped 1 such finding of the devops-cli tree, and the 11 findings that stay are values in strings.
- [A source language that the pattern does not name keeps the false positive] → the pattern lists the 16 extensions of the issue, README repeats the list, and a later change adds an extension in the two patterns and in README. The guard is still correct for that language, because the text rule refuses each name of it.
- [A gitleaks release changes the log format] → the `expect_log` case greps the rule name, which the log states as the `RuleID` and as the fingerprint, and not the layout of the line.
- [A later case of the script writes a literal host name of a local network] → the guard of this repository fails the job `Private-data guard / Scan` on the pull request, and the header comment of the script names the reason, with the variable form.
- [A caller keeps the false positive until it updates the pin] → the pull request type `fix` makes a patch release, and Renovate moves the pin of a caller that names this repository (README.md, "Releases"). dan-petty/devops-cli#8549 keeps its own copy with a workaround for `.py` files until it extends the shared rules at that release.
- [The measurement of the issue on the devops-cli tree needs a clone of dan-petty/devops-cli at f79fcb4ca, which this repository does not hold] → the 5 attribute cases hold each form of the issue offline, and the run on the devops-cli tree is a post-merge check that names its command and its result.

## Migration Plan

None: the config ships with the next patch release of this repository, and a caller passes no new input, secret or template answer. A caller that extends the shared rules keeps its own rules and allowlists, because `[extend] path` merges the rules and appends the allowlists of the extended file (`openspec/specs/shared-workflow-private-data/spec.md:31-36`).
