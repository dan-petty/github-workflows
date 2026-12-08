# Proposal

## Why

Issue #184: the shared rule `local-network-name` of `.gitleaks.toml:60-68` (v0.8.19, unchanged on `main` at dfa3d28) reads each dotted name that ends in `.lan` or `.local` as a host name of a local network. The rule is case-insensitive and a `(` or a space after the name ends a match, so an attribute access of source code matches it, such as `<module>.local` or `<Class>.LOCAL`. The issue gives the measurement: on a `git archive` of `src/` of dan-petty/devops-cli at f79fcb4ca, gitleaks 8.30.1 gives 25 findings of the rule, and 13 of them are attribute access, at 13 named lines. The workflow `private-data.yml` and the hook `private-data-guard` run the same rules (`.github/workflows/private-data.yml:31-33` and `.pre-commit-hooks.yaml:8-11`), so each repository that calls them gets these false positives, and the hook runs `scripts/private-data-scan.sh` with no config of the caller (README.md:804-809), so a caller cannot allow the attributes in the hook. A new attribute of this form fails a run again.

## What Changes

- `.gitleaks.toml`: the rule `local-network-name` keeps its regex and its `cluster.local` allowlist, and it gains a rule allowlist `[[rules.allowlists]]` whose `paths` match the source code files, so it scans no source code file.
- `.gitleaks.toml`: the new rule `local-network-name-code` holds a rule `path` with the same file pattern. It matches a name that ends in `.lan` or `.local` only when a `"`, `'`, `//` or `@` directly precedes it, with the same case-insensitive name pattern as `local-network-name`, and it copies the `cluster.local` allowlist. So a host name in a string, a URL or an address of a source file still fails, and an attribute passes.
- `.gitleaks.toml`: the header comment states which path allowlists the file holds, because it says today that the one path allowlist skips only tool output and the checkout of the guard (`.gitleaks.toml:8-9`).
- `tests/test-private-data-scan.sh`: the helper `expect` takes an optional file name, `file.txt` when a call names none, and the new variable `upper_local=LOCAL` joins `dev`, `lan` and `local_tld` to build each new value at run time. The script gains 11 cases for the rule `local-network-name-code` and 1 `expect_log` case, so it holds 60 cases in place of 48, and each of the 48 present cases keeps its exit code.
- `README.md`, section "Private-data guard": the paragraph that lists the rules names the rule `local-network-name-code`, the source code files that it scans, the anchor that it needs, and its limit for a comment or a docstring of source code.
- No script code changes: `scripts/private-data-scan.sh`, `private-data.yml` and `.pre-commit-hooks.yaml` stay as they are, and the fix uses the native fields of gitleaks.
- The change fits one pull request.
- The change carries a spec delta and no `skip_specs: true`: the guard refuses other files after the change, which is behavior that a consumer observes. The delta adds 2 requirements to `shared-workflow-private-data`, the capability that owns the shared rules of the guard.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-private-data`: the delta adds the requirement `A host name of a local network in source code is refused after an anchor`, which states the rule `local-network-name-code`, its rule `path`, its anchor and its `cluster.local` allowlist, and the requirement `The text rule scans no source code file`, which states the rule allowlist of `local-network-name`. No existing requirement changes: `openspec/specs/shared-workflow-private-data/spec.md:10` names the shared rules of `.gitleaks.toml` and no rule of them, so the delta adds the facts of the two rules and repeats no text.

## Impact

- Each caller of `private-data.yml` and of the hook `private-data-guard` gets the fix with the next patch release of this repository, because the workflow and the hook run the rules of the tag that the caller pins (README.md, "Pin a release"). A host name in a comment or a docstring of a source code file with no quote, `//` or `@` before it passes after the change, which is the limit of the design.
- This repository: `.gitleaks.toml`, `tests/test-private-data-scan.sh` and `README.md`. The guard of this repository keeps its exit code 0.
- No input, secret, template question or workflow name changes, so the change is not breaking. Its type is `fix`, which makes a patch release (README.md, "Releases").
- dan-petty/devops-cli#8549 keeps its own copy of the rule with a workaround for `.py` files. That issue can drop the workaround when it extends the shared rules at the next release; this change plans no edit there.

## Feasibility

Confirmed on 2026-12-07 against gitleaks 8.30.1 and the staged tree, whose `.gitleaks.toml`, `tests/test-private-data-scan.sh` and `README.md` are the files of `main` at dfa3d28.

- The rule is as the issue states: `.gitleaks.toml:60-68` holds the rule `local-network-name`, with `regex = '''(?i)(?:^|[^a-z0-9_.-])((?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+(?:lan|local))(?:[^a-z0-9_.-]|\.[^a-z0-9]|\.$|$)'''` and the allowlist of `cluster\.local`. `version.txt` holds `0.8.19`, and `git diff --stat dfa3d28 -- .gitleaks.toml` prints nothing, so the file of the staged tree is the file of `main`.
- The present test holds 48 cases and no case of source code: `bash tests/test-private-data-scan.sh` printed `48 of 48 cases passed` with gitleaks 8.30.1, and the helper `expect` writes `"$dir/file.txt"` for each case (`tests/test-private-data-scan.sh:34`). The 4 cases of the rule are `lan-name`, `local-name`, `cluster-local` and `local-file-name` (`tests/test-private-data-scan.sh:110-114`).
- gitleaks 8.30.1 takes the two fields that the design needs. A rule takes a `path` regex, and a rule allowlist takes `paths` regexes: a prototype of the new `.gitleaks.toml` in a scratch copy of `scripts/` and `tests/` printed `60 of 60 cases passed`, and the 48 present cases kept their exit codes. The same prototype gave `local-network-name-code` for `host = "…local"` in a `.py` file and `local-network-name` for the same host name in a `file.txt`, from `gitleaks dir <dir> --config .gitleaks.toml --report-format json --report-path <file>`.
- The prototype holds the 13 attribute forms of the issue as 5 cases that expect the exit code 0: a call of the attribute `local` of the module `threading`, the attribute `local` of `self`, the key `local` of `pins`, the part `local` of `version` and the member `LOCAL` of `TrialReason`. With the staged rules they exit 1, and the prototype printed `53 of 60 cases passed`, so the test fails before the fix and passes after it.
- The prototype passed the guard of this repository: `scripts/private-data-scan.sh dir .` in the scratch copy exited 0 with `no leaks found`, so the new case values, which the script builds at run time, put no refused value in the script itself. `shellcheck tests/test-private-data-scan.sh` exited 0, and `python3 -c 'import tomllib; tomllib.load(open(".gitleaks.toml", "rb"))'` read the prototype config.
- The measurement of the issue on dan-petty/devops-cli is not reproducible here: this repository holds no tree of dan-petty/devops-cli, and the plan environment has no clone of it. The numbers 25 findings, 13 attribute findings and 11 findings after the fix are those of the issue. The 5 attribute cases hold each of the 6 forms that the issue names, because the member `LOCAL` of `TrialReason` and the member `LOCAL` of `BrainRead` are one form, and the run on the devops-cli tree is a post-merge check of the change.
- The limit is as the issue states: a `.py` file that holds a host name of a local network in a comment with no quote, `//` or `@` before it passes, and the prototype gave the exit code 0 for the content `# printer.<lan>`. The test holds that case, and README states the limit.
- The first checks against the real system are `bash tests/test-private-data-scan.sh`, which must print `60 of 60 cases passed`, and `scripts/private-data-scan.sh dir .`, which must exit 0.

## Existing Tool Considered

gitleaks (https://github.com/gitleaks/gitleaks), MIT, which the guard already runs at 8.30.1: the alternatives check of 2026-12-07 in the issue body records the verdict `in-use`. A rule `path` limits one rule to the matching files, and a rule allowlist `[[rules.allowlists]]` with `paths` skips files for one rule (since v8.21.0). The change uses these two fields and builds no script code, so it has no build cost: the cost is about 14 new lines of `.gitleaks.toml`, 12 cases and 1 paragraph of README. The change deletes no internal code and no test: it keeps the regex and the `cluster.local` allowlist of `local-network-name`, and the 48 present cases.

## Dependencies

None.
