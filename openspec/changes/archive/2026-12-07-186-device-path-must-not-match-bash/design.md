# Design

## Context

- The guard runs one rule set for each caller: `private-data.yml` and the hook `private-data-guard` run `scripts/private-data-scan.sh`, which runs gitleaks with `.gitleaks.toml` of the checkout of the script (`scripts/private-data-scan.sh:22-27`). The hook sets no `GITLEAKS_CONFIG` (`.pre-commit-hooks.yaml:8-13`), so a caller cannot change the rules of the hook (README.md:804-809).
- `.gitleaks.toml:70-81` holds the rule `device-path`, which refuses each path under `/dev/`, with `secretGroup = 1` and one allowlist whose `regexes` admit `/dev/null`, `/dev/fd`, `/dev/pts` and `/dev/shm`. Bash opens a TCP or UDP socket for the bare `/dev/<proto>` and for `/dev/<proto>/<host>/<port>`, so the rule refuses a path that names no hardware.
- gitleaks 8.30.1 is the version of this environment and the version that the issue measured, and the workflow runs the gitleaks of the devtools image tag of its own commit. A rule allowlist `[[rules.allowlists]]` takes `regexes`, and `secretGroup = 1` makes the secret of each finding the path, so a `regexes` entry compares the path.
- `tests/test-private-data-scan.sh` writes one file per case and compares the exit code of the guard: 1 for a finding, 0 for none. The block "Device paths" is `tests/test-private-data-scan.sh:116-121`, and the script builds each private value at run time, so the guard of this repository admits the script itself (`tests/test-private-data-scan.sh:6-7`).
- README.md:785-787 is the one sentence that lists the allowlist entries, and it names the pseudo-devices such as `/dev/null` only.
- The hook `gitleaks` of `.pre-commit-config.yaml` runs `scripts/private-data-scan.sh git --pre-commit --staged` on each commit, so each commit of this change passes the staged rules of its own tree.

## Goals / Non-Goals

**Goals:**

- The guard admits the bare Bash socket name and the host-and-port form, and it keeps refusing each other path under `/dev/`, including a socket path with a further part after the port and a device name that only starts with a socket name.
- The rules `private-ipv4` and `local-network-name` keep refusing the host part of a socket path, and each present case, rule and allowlist entry stays.
- One entry of one allowlist holds the change, with no script code, so one release reaches each caller.

**Non-Goals:**

- No change of `scripts/private-data-scan.sh`, of `private-data.yml`, of `.pre-commit-hooks.yaml`, of `ci.yml` or of the template.
- No change of the `regex`, the `secretGroup` or the `description` of the rule `device-path` and of its allowlist, and no change of the other rules and of the top-level path allowlist.
- No allowlist of a caller config: the hook reads no config of the caller.

## Decisions

- **One entry in the `regexes` of the present rule allowlist of `device-path`.** That field is the native one for the job: `secretGroup = 1` makes the secret the path, and the allowlist of lines 76-81 already uses `regexes` for the pseudo-devices. The prototype of the change, on gitleaks 8.30.1, printed `56 of 56 cases passed`, and the script with the staged config printed `52 of 56 cases passed`.
- **The entry `^/dev/(?:tcp|udp)(?:/[A-Za-z0-9_.:-]+/[A-Za-z0-9_-]+)?$`, with both ends anchored and the port last.** The host class holds the dot, the dash and the underscore of a name, and the colon, which the issue's entry gives for an IPv6 host; the port class holds a number and a service name, which Bash accepts. The prototype gave the exit code 0 for the bare name and for the host-and-port form, and the exit code 1 for a path with a part after the port and for a device name that only starts with the socket name.
- **Keep the `description` of the allowlist and the text of the rule.** A socket path names no hardware either, so the sentence "which name no hardware" holds, and the issue's check `grep -n 'tcp|udp' .gitleaks.toml` prints 1 line, which a description would not add to. The description of the rule, `A device path, which names the hardware of one host`, stays as it is for the same reason.
- **Keep the rules `private-ipv4` and `local-network-name` as they are.** Their regexes read the host part of the path, because `/` is a boundary on each side: the prototype gave the exit code 1 for a socket path with an RFC 1918 host and for a socket path with a `.local` host, and the cases `tcp-socket-private-address` and `tcp-socket-local-name` hold them.
- **8 cases in the block "Device paths", each value built at run time with `$dev` and `ip`.** The script states that it holds no value that the guard refuses (`tests/test-private-data-scan.sh:6-7`), and the issue asks for `$dev`. A literal socket path in the script would make the test file depend on the very entry that it tests, so a later change of the entry would leave the file refused by the rule. The prototype of the script with the 8 cases exits 0 under the staged config, so the run-time values keep the guard of this repository clean.
- **The new cases keep the shape of the present ones: one `expect` call each, and a name with the prefix of the path form (`tcp-` or `udp-`).** The helper `expect` needs no change, and the 48 present calls keep their text.
- **The artifacts of this change name the socket names by shape, `/dev/<proto>` and `/dev/<proto>/<host>/<port>`, and the README sentence of group 2 holds the literal names.** The staged rule refuses the literal path: a scratch file that held the bare name and a redirection to a host got 2 findings of `device-path`. The hook `gitleaks` runs the staged rules on each commit, so a plan commit that held the literal path would fail the guard that this change fixes, and the plan lands before the entry. The commit of group 1 carries the entry, so the guard admits the literal names of the commit of group 2.
- **README, "Private-data guard", extends the allowlist sentence with the two names, the optional `/host/port` and the reason.** The section is the one place that lists the allowlist entries, and the issue asks for the names there. The sentence stays inside the section's paragraph, so a reader of the guard finds each admitted value in one place.
- **The delta adds 2 requirements to `shared-workflow-private-data`, the capability that owns the shared rules.** No existing requirement states an allowlist entry of a rule (`openspec/specs/shared-workflow-private-data/spec.md:10`), so nothing is MODIFIED, and the delta of #184 adds other requirements to the same capability with no conflict.
- **This change lands in a pull request of its own, after the change of #184.** `openspec/config.yaml:11-13` plans one issue as one change and one pull request, and the change of #184 already holds its own delta and tasks. The owner decision of 2026-12-01 allows no parallel pull requests on the same 3 files, so the pull request of this change branches from the `main` that holds #184.

## Risks / Trade-offs

- [A socket path with a further part after the port passes] → the entry ends with the port class and `$`, and the case `tcp-socket-extra-part` holds the refusal. The rejected broad entry `^/dev/(?:tcp|udp)(?:/.*)?$` admitted that path in the prototype.
- [A device whose name starts with `tcp` or `udp` passes] → the entry needs `/` or the end of the path after the name, and the case `tcp-prefix-device` holds the refusal of `device: /$dev/tcp0`.
- [A later gitleaks changes how a rule allowlist compares the secret] → the case set fails, so a release that changes it shows in `tests/test-private-data-scan.sh` before a caller takes the pin.
- [A socket path to a public host passes, which a person could read as a hole] → the path names a socket and no hardware, which is the intent of the rule, and the address and name rules still refuse a private host. README states that the socket names name no hardware.
- [A caller keeps the false finding until it moves the pin] → the change is a `fix`, which makes a patch release, and Renovate moves the pin of a caller that names this repository (README.md, "Releases"). dan-petty/devops-cli#8549 keeps its local copy until then.
- [A plan or a test writes the literal socket path] → the guard of this repository fails the job `Private-data guard / Scan` on the pull request, and the hook refuses the commit; the tasks name the run-time form for the test and the shape form for the artifacts.

## Migration Plan

None: the config ships with the next patch release, and a caller passes no new input, secret or template answer. A caller whose own config extends the shared rules keeps its rules and allowlists, and it can drop an allowlist entry for the socket names, as dan-petty/devops-cli#8549 does, after it extends the shared rules of the release that holds this change.

## Rejected alternatives

- **Each caller allows the socket names in its own config.** The hook reads no config of the caller (README.md:804-809, and `.pre-commit-hooks.yaml:8-13` sets no `GITLEAKS_CONFIG`), so the false finding stays for the hook, and each caller repeats the work that one shared entry does.
- **Replace the rule with a list of hardware device names, such as disks and GPUs.** A fixed list misses a new class of device, and the present design refuses each path under `/dev/` and admits the known pseudo-devices. The prototype kept the one hardware finding of the devops-cli archive, `docs/agent/archive/calibration-records.md:194`.
- **Allow `^/dev/(?:tcp|udp)(?:/.*)?$`.** The prototype with that entry gave the exit code 0 for `exec 3<>/$dev/tcp/example.com/80/extra`, so it also admits a device path with more parts after the port, which is what the rule exists to refuse.
- **Allow only the bare names, `^/dev/(?:tcp|udp)$`.** The prototype with that entry kept the exit code 1 for the redirection to a socket with a host and a port, which is the common form of the issue and one of its acceptance cases.
- **Add a rule allowlist `paths` to the rule `device-path`.** A `paths` entry matches a file, not a secret, so a file that holds one socket path would also admit each hardware path of that file; the rule allowlist `regexes` compares the path itself.
- **Write a rule allowlist in `scripts/private-data-scan.sh`, as the script writes the rule `private-domain`.** The script appends one rule for a value of the environment variable (`.gitleaks.toml:5-7`), and an allowlist written there would live in code with no config file to read and no test of the config; the native allowlist of gitleaks holds the entry with no code.
- **Write the literal socket paths in the artifacts of this change.** The staged rule refuses the literal path, and the hook `gitleaks` of `.pre-commit-config.yaml` runs the staged rules on each commit, so the plan commit would fail the guard before the entry lands.
