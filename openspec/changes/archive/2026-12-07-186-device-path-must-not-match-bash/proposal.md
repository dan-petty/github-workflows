# Proposal

## Why

Issue #186 reports that the shared rule `device-path` of `.gitleaks.toml` refuses each path under `/dev/`, and that its allowlist of pseudo-devices does not hold the two Bash socket names: the bare `/dev/<proto>` and the form `/dev/<proto>/<host>/<port>`, where `<proto>` is `tcp` or `udp`. Bash opens a TCP or UDP socket for them, so they name no hardware, and the Bash manual lists them with `/dev/fd/fd`, `/dev/stdin`, `/dev/stdout` and `/dev/stderr`, which the allowlist already admits. The guard refuses a redirection to a socket, a `bash -c` string with one and a document that names one, so the triage of 2026-12-06 gives 6 `device-path` findings on dan-petty/devops-cli at f79fcb4ca, of which 5 are these socket names. The hook `private-data-guard` runs the shared rules with no config of the caller (README.md:804-809), so a caller cannot allow them, and dan-petty/devops-cli#8549 keeps a local copy of the rule as a workaround.

## What Changes

- `.gitleaks.toml`: the rule `device-path` keeps its `regex`, its `secretGroup` and its allowlist, and the `regexes` of that allowlist gain one entry, `^/dev/(?:tcp|udp)(?:/[A-Za-z0-9_.:-]+/[A-Za-z0-9_-]+)?$`. The entry admits the bare socket name and the host-and-port form, and it refuses a socket path with a further part after the port and a device name that only starts with `tcp` or `udp`.
- `tests/test-private-data-scan.sh`: the block "Device paths" gains 8 cases, 4 that expect the exit code 0 and 4 that expect 1, and the script builds each value at run time with `$dev`, as the present cases do. The script holds 56 cases in place of 48, and each of the 48 present cases keeps its expected exit code.
- `README.md`, section "Private-data guard": the allowlist sentence names the two Bash socket names beside the pseudo-devices such as `/dev/null`.
- No script code: `scripts/private-data-scan.sh`, `.github/workflows/private-data.yml` and `.pre-commit-hooks.yaml` stay as they are, and the change uses the native rule allowlist of gitleaks.
- The change carries a spec delta and no `skip_specs: true`: the guard admits files that it refuses today, which is behavior that a consumer observes. The delta adds 2 requirements to `shared-workflow-private-data`, the capability that owns the shared rules of the guard.
- The change fits one pull request, which lands after the change of #184 (see "Dependencies").

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `shared-workflow-private-data`: the delta adds the requirement `A Bash socket path is a pseudo-device`, which states the allowlist entry and the two path forms that stay refused, and the requirement `A socket path keeps the address and local-name rules`, which states that the entry applies to the rule `device-path` only. No existing requirement changes: `openspec/specs/shared-workflow-private-data/spec.md:10` names the shared rules of `.gitleaks.toml` and no allowlist entry of them.

## Impact

- Each caller of `private-data.yml` and of the hook `private-data-guard` gets the fix with the next patch release of this repository, because the workflow and the hook run the rules of the tag that the caller pins (README.md, "Pin a release"). A socket path with a private address or with a name of a local network stays refused, because the other rules keep their text.
- This repository: `.gitleaks.toml`, `tests/test-private-data-scan.sh` and `README.md`. The guard of this repository keeps its exit code 0.
- No input, secret, template question or workflow name changes, so the change is not breaking. Its type is `fix`, which makes a patch release (README.md, "Releases").
- dan-petty/devops-cli#8549 keeps its own copy of the rule with the socket names in its allowlist. That issue can drop the workaround when it extends the shared rules at the next release; this change plans no edit there.

## Feasibility

Confirmed on 2026-12-07 against gitleaks 8.30.1 and the staged tree, whose `.gitleaks.toml`, `tests/test-private-data-scan.sh` and `README.md` are unchanged from `dfa3d28` on `origin/main` at `11f4c28`.

- The rule is as the issue states: `.gitleaks.toml:70-81` holds the rule `device-path` with `secretGroup = 1` and the allowlist of lines 76-81, which admits `/dev/null`, `/dev/fd`, `/dev/pts` and `/dev/shm` and no socket name. `version.txt` holds `0.8.20`, and `git diff --stat 11f4c28 -- .gitleaks.toml tests/test-private-data-scan.sh README.md` prints nothing.
- The present script holds 48 cases: `bash tests/test-private-data-scan.sh` printed `48 of 48 cases passed`, and the block "Device paths" is `tests/test-private-data-scan.sh:116-121`.
- A prototype of the new `.gitleaks.toml` and of the 8 new cases, in a scratch copy of the tree, printed `56 of 56 cases passed` with gitleaks 8.30.1, and `shellcheck tests/test-private-data-scan.sh` exited 0. The same script with the 8 cases and the staged config printed `52 of 56 cases passed` and failed the 4 cases that expect the exit code 0, so the test fails before the fix and passes after it.
- `grep -n 'tcp|udp' .gitleaks.toml` prints 1 line in the prototype, the new entry, and `python3 -c 'import tomllib; tomllib.load(open(".gitleaks.toml", "rb"))'` read the prototype config.
- The measurement of the issue reproduces. On an archive of dan-petty/devops-cli at f79fcb4ca, `gitleaks dir . --config <path> --report-format json --report-path r.json` gave 6 findings of the rule `device-path` with the staged rules, 5 of them in archived OpenSpec files and one in `docs/agent/archive/calibration-records.md:194`, and `jq '[.[] | select(.RuleID == "device-path")] | length' r.json` printed 1 with the prototype rules, the hardware path of `calibration-records.md:194`.
- The guard of this repository exits 0 with the prototype: `scripts/private-data-scan.sh dir .` printed `no leaks found`, also with the 8 new cases and the staged config, because the script builds each new value at run time.
- The artifacts of this change name the socket names by shape, `/dev/<proto>` and `/dev/<proto>/<host>/<port>`, and not literally: the staged rule refuses the literal path, and the hook `gitleaks` of `.pre-commit-config.yaml` runs the staged rules on the changes of each commit, so a plan commit that held the literal path would fail the guard that this change fixes. README holds the literal names in the commit of group 2, which lands after the commit of group 1 that carries the new entry.
- The first checks against the real system are `bash tests/test-private-data-scan.sh`, which must print `56 of 56 cases passed`, and `scripts/private-data-scan.sh dir .`, which must exit 0.

## Existing Tool Considered

gitleaks (https://github.com/gitleaks/gitleaks), MIT, which the guard already runs at 8.30.1: the alternatives check of 2026-12-07 in the issue body records the verdict `in-use`. A rule allowlist `[[rules.allowlists]]` with `regexes` compares the secret of each finding by default, and `secretGroup = 1` makes that secret the path (`https://github.com/gitleaks/gitleaks#configuration`). The change uses that field and builds no code, so it has no build cost: about 1 line of `.gitleaks.toml`, 8 cases of the test and 2 lines of README. The change deletes no internal code and no test: it keeps the rule, its allowlist and the 48 present cases.

## Dependencies

- #184 changes the same three files: `.gitleaks.toml`, `tests/test-private-data-scan.sh` and `README.md`, section "Private-data guard". The plan of #184 writes the change `184-local-network-name-must-not-match`, and that change lands first; this change branches from the new `main`, because the owner decision of 2026-12-01 allows no parallel pull requests on the same files.
- Both deltas ADD requirements to `shared-workflow-private-data` and neither MODIFIES, REMOVES nor RENAMES a requirement, so the two changes merge with no conflict of a requirement.
- The issue asks for one pull request that closes #184 and #186. This change lands in a pull request of its own, because `openspec/config.yaml:11-13` plans one roadmap item as one change and one pull request into `main`, and because the change of #184 already holds its own delta and its own tasks. A pull request that closed both issues would carry two changes. The body of this pull request says why it lands after the one of #184.
- No other dependency.
