# Tasks

## 1. Admit the Bash socket paths in the rule `device-path`

Kind: behavior. Reads: `.gitleaks.toml`, `tests/test-private-data-scan.sh`, `scripts/private-data-scan.sh`, `openspec/changes/186-device-path-must-not-match-bash/specs/shared-workflow-private-data/spec.md`, `openspec/changes/186-device-path-must-not-match-bash/design.md`. Changes: `tests/test-private-data-scan.sh`, `.gitleaks.toml`.

- [x] 1.1 In `tests/test-private-data-scan.sh`, add the 3 lines of comment and the 8 cases of the block below after the line `expect 0 not-a-device "path: /var/$dev/sda and https://example.com/$dev/sda"`, which ends the block "Device paths". Change no other line of the script, so the 48 present cases keep their call and their expected exit code. Each value is built at run time with `$dev`, `$local_tld` and `ip`, as the present cases are:

  ```bash
  # Bash socket paths: a redirection, a command string and a document hold one, and the rule device-path
  # admits the bare name and the host and port form. A further part after the port, and a device name
  # that only starts with a socket name, still fail.
  expect 0 tcp-socket-redirect "exec 3<>/$dev/tcp/example.com/80"
  expect 0 udp-socket-rfc5737 "exec 3<>/$dev/udp/$(ip 192 0 2 53)/53"
  expect 0 tcp-socket-bash-c "bash -c '</$dev/tcp/localhost/5432'"
  expect 0 tcp-socket-bare-text "bash /$dev/tcp"
  expect 1 tcp-socket-private-address "exec 3<>/$dev/tcp/$(ip 192 168 1 10)/80"
  expect 1 tcp-socket-local-name "exec 3<>/$dev/tcp/printer.$local_tld/80"
  expect 1 tcp-socket-extra-part "exec 3<>/$dev/tcp/example.com/80/extra"
  expect 1 tcp-prefix-device "device: /$dev/tcp0"
  ```

  The script then holds 56 cases in place of 48. The 4 cases that expect the exit code 0 fail before 1.2, because the staged rule refuses each path under `/dev/`, and the 4 cases that expect the exit code 1 pass before and after it.
  - Verification: `$ tests/test-private-data-scan.sh` prints `52 of 56 cases passed` before 1.2, with a `FAIL` line for each of the cases `tcp-socket-redirect`, `udp-socket-rfc5737`, `tcp-socket-bash-c` and `tcp-socket-bare-text`
  - Verification: `$ shellcheck tests/test-private-data-scan.sh` exits 0
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0 and prints the line `no leaks found`
- [x] 1.2 In `.gitleaks.toml`, add one entry to the `regexes` of the `[[rules.allowlists]]` of the rule `device-path`, after the entry of `/dev/fd`, `/dev/pts` and `/dev/shm`. Change no other line: keep the `regex`, the `secretGroup` and the `description` of the rule, and the `description` and the other entries of the allowlist. The allowlist then reads as these 7 lines, from its `[[rules.allowlists]]` line to the closing bracket:

  ```toml
  [[rules.allowlists]]
  description = "The pseudo-devices of each Linux host and container, which name no hardware"
  regexes = [
    '''^/dev/(?:null|zero|full|random|urandom|stdin|stdout|stderr|tty|ptmx|termination-log)$''',
    '''^/dev/(?:fd|pts|shm)(?:/[A-Za-z0-9_.-]+)?$''',
    '''^/dev/(?:tcp|udp)(?:/[A-Za-z0-9_.:-]+/[A-Za-z0-9_-]+)?$''',
  ]
  ```

  The new entry admits the bare socket name and the host-and-port form of a Bash TCP or UDP socket, and it ends at the port, so a path with a further part after the port and a device name that only starts with `tcp` or `udp` stay refused.
  - Verification: `$ tests/test-private-data-scan.sh` exits 0 and prints `56 of 56 cases passed`
  - Verification: `$ grep -n 'tcp|udp' .gitleaks.toml` prints 1 line, the new entry
  - Verification: `$ python3 -c 'import tomllib; tomllib.load(open(".gitleaks.toml", "rb"))'` exits 0
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0 and prints the line `no leaks found`

## 2. Name the Bash socket paths in README

Kind: documents. Reads: `README.md`, `.gitleaks.toml`, `openspec/changes/186-device-path-must-not-match-bash/specs/shared-workflow-private-data/spec.md`. Changes: `README.md`.

- [x] 2.1 In `README.md`, section "Private-data guard", replace the 3 lines of the allowlist sentence, from `allowlist admits the k3s default cluster CIDR` to `holds a case for each rule.`, with these 5 lines:

  ```text
  allowlist admits the k3s default cluster CIDR `10.42.0.0/16` and Service CIDR `10.43.0.0/16`, the
  block of each private range (such as `10.0.0.0/8`), the Kubernetes cluster domain, the pseudo-devices
  such as `/dev/null`, and the Bash socket names `/dev/<proto>` and `/dev/<proto>` with an optional
  `/host/port`, which open a TCP or UDP socket and name no hardware. `tests/test-private-data-scan.sh`
  holds a case for each rule.
  ```

  The 3rd line holds `/dev/<proto>` twice: write `tcp` in the first one and `udp` in the second one, so README holds the two literal socket names that the acceptance criteria of #186 ask for. This task writes them as `/dev/<proto>` because the staged rule refuses the literal path and this plan lands before 1.2 (design.md, Decisions), while the commit of group 1 carries the entry of 1.2 before this one, so the guard admits the literal names here. Change no other line of the section, and write no value that the guard refuses: name a host by its shape, not with a name of a network.
  - Verification: `$ grep -n 'dev/tcp' README.md` prints 1 line, the 3rd line of the sentence, in the section "Private-data guard"
  - Verification: `$ grep -n 'dev/udp' README.md` prints 1 line, the same line
  - Verification: `$ ! grep -n 'dev/<proto>' README.md` exits 0 and prints nothing
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0 and prints the line `no leaks found`

## Criteria

- Group 1: `.gitleaks.toml` holds the new entry in the `regexes` of the allowlist of the rule `device-path`, and `grep -n 'tcp|udp' .gitleaks.toml` prints 1 line. The script holds the 8 cases and prints `56 of 56 cases passed`, and each of the 48 present cases keeps its expected exit code. The guard of this repository exits 0.
- Group 2: README, "Private-data guard", names the two Bash socket names in the allowlist sentence, and the sentence names the socket, the optional `/host/port` and the reason. `grep -n 'dev/tcp' README.md` prints 1 line of that section.
- The 2 requirements and their 4 scenarios of `openspec/changes/186-device-path-must-not-match-bash/specs/shared-workflow-private-data/spec.md` hold: each named case of `tests/test-private-data-scan.sh` gets its exit code, and the guard exits 0 on the tree of this repository.
- The measurement of #186 holds on the archive of dan-petty/devops-cli at f79fcb4ca: the rule `device-path` gives 1 finding in place of 6, and the one finding is the hardware path of `docs/agent/archive/calibration-records.md`.

## Workflow follow-up

- Pending an agent: after the merge, run `tests/test-private-data-scan.sh` and `grep -n 'dev/tcp' README.md` on `main`, and post one comment with the last line of the script, which must be `56 of 56 cases passed`, the number of lines that start `FAIL`, which must be 0, and the line that `grep` prints, which must be one line of the section "Private-data guard".
- Pending an agent: after the merge, run `git clone --quiet https://github.com/dan-petty/devops-cli /tmp/186-devops-cli`, then `git -C /tmp/186-devops-cli checkout --quiet f79fcb4ca`, then `rm -rf /tmp/186-devops-cli-tree && mkdir -p /tmp/186-devops-cli-tree && git -C /tmp/186-devops-cli archive f79fcb4ca | tar -x -C /tmp/186-devops-cli-tree`, then `gitleaks dir /tmp/186-devops-cli-tree --config .gitleaks.toml --report-format json --report-path /tmp/186-devops-cli.json`, then `jq '[.[] | select(.RuleID == "device-path")] | length' /tmp/186-devops-cli.json`, and post one comment with the number, which must be 1, and the path of that one finding, which must be `docs/agent/archive/calibration-records.md`. The issue gives 1 in place of 6. The run needs network access and a clone of dan-petty/devops-cli; after 1 failed retry the agent posts the evidence in one comment, and the 8 cases of group 1 hold each form of the issue offline.
- Pending a person: the merge of this pull request, which closes #186 only and follows the merge of the pull request of #184, because the merge of a pull request outside homelab stays with a person.
