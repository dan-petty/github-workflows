# shared-workflow-private-data Specification

## Purpose

The reusable workflow `private-data.yml` gives each repository one job that scans its files for secrets and private data, with the shared rules and the gitleaks version of the release that the repository pins.

## Requirements

### Requirement: One job scans the files of the caller
The reusable workflow `private-data.yml` SHALL run one job with the name `Scan` on the repository of the caller, in a container with the devtools image. The job SHALL run `scripts/private-data-scan.sh dir .` of the commit of the workflow with the shared rules of `.gitleaks.toml` of that commit and the gitleaks of the image. The job SHALL fail on a finding, and SHALL ask for the permission `contents: read` only.

#### Scenario: A repository with no finding
- **WHEN** a pull request of this repository runs the job `private-data` of `ci.yml`, which calls `./.github/workflows/private-data.yml`
- **THEN** the live check of the check runs of the head commit gives `Private-data guard / Scan` with the conclusion `success`

#### Scenario: The checkout of the guard
- **WHEN** `tests/test-private-data-scan.sh` scans a folder whose `.workflow-source` holds a private address
- **THEN** the case reports no finding

### Requirement: The caller passes the private domains by name
`private-data.yml` SHALL declare the optional secret `PRIVATE_DOMAINS`. The job SHALL refuse each domain of the secret and each subdomain of it. With no value, the job SHALL write a warning and run the other rules.

#### Scenario: A domain of the variable
- **WHEN** `tests/test-private-data-scan.sh` scans a subdomain of a domain of `PRIVATE_DOMAINS`
- **THEN** the case reports a finding of the rule `private-domain`

#### Scenario: No value
- **WHEN** `tests/test-private-data-scan.sh` scans a file with no `PRIVATE_DOMAINS`
- **THEN** the log says that the rule `private-domain` did not run

### Requirement: A caller extends the shared rules with its own config
`private-data.yml` SHALL declare the `string` input `gitleaks-config`, empty by default. With a value, the job SHALL run gitleaks with that file, and each rule and allowlist that the file adds SHALL apply with the shared rules. With no value, the job SHALL read no gitleaks config file of the caller. The guard SHALL exit 2 when the file does not exist, or when it does not give the rule `private-ipv4`.

#### Scenario: A config that adds a rule and an allowlist
- **WHEN** `tests/test-private-data-scan.sh` runs the guard with a config that extends `.workflow-source/.gitleaks.toml`
- **THEN** its allowlist admits a file, its rule refuses a file, and the shared rules, the default rules and the rule `private-domain` refuse their files

#### Scenario: A config that does not extend the shared rules
- **WHEN** `tests/test-private-data-scan.sh` runs the guard with a config that only sets `useDefault`
- **THEN** the guard exits 2 and names the config

#### Scenario: A config that does not exist
- **WHEN** `tests/test-private-data-scan.sh` runs the guard with `GITLEAKS_CONFIG` of a missing file
- **THEN** the guard exits 2 and names the file

### Requirement: A pre-commit hook runs the guard on the staged changes
`.pre-commit-hooks.yaml` SHALL declare the hook `private-data-guard`, which runs `scripts/private-data-scan.sh git --pre-commit --staged` with the shared rules of the checkout that holds the script.

#### Scenario: The manifest is valid
- **WHEN** `pre-commit validate-manifest .pre-commit-hooks.yaml` runs
- **THEN** it exits 0

#### Scenario: A staged private address
- **WHEN** `pre-commit try-repo <this repository> private-data-guard` runs in a repository whose staged file holds a private address
- **THEN** the hook fails

### Requirement: A Bash socket path is a pseudo-device

The rule `device-path` SHALL carry, in the `regexes` of its `[[rules.allowlists]]`, the entry `^/dev/(?:tcp|udp)(?:/[A-Za-z0-9_.:-]+/[A-Za-z0-9_-]+)?$`, so that it admits the bare socket name and the host-and-port form of a Bash TCP or UDP socket. It SHALL refuse a socket path with a further path part after the port, and a device name that only starts with a socket name.

#### Scenario: A socket path of a redirection, a command and a document

- **WHEN** `tests/test-private-data-scan.sh` runs its cases `tcp-socket-redirect`, `udp-socket-rfc5737`, `tcp-socket-bash-c` and `tcp-socket-bare-text`, which write the redirection `exec 3<>/$dev/tcp/example.com/80`, the redirection `exec 3<>/$dev/udp/$(ip 192 0 2 53)/53`, the command `bash -c '</$dev/tcp/localhost/5432'` and the text `bash /$dev/tcp`
- **THEN** each case gets the exit code 0

#### Scenario: A socket path with a part after the port, and a device name that starts with a socket name

- **WHEN** `tests/test-private-data-scan.sh` runs its cases `tcp-socket-extra-part` and `tcp-prefix-device`, which write `exec 3<>/$dev/tcp/example.com/80/extra` and `device: /$dev/tcp0`
- **THEN** each case gets the exit code 1

### Requirement: A socket path keeps the address and local-name rules

The allowlist entry of the requirement `A Bash socket path is a pseudo-device` SHALL apply to the rule `device-path` only, so the rules `private-ipv4` and `local-network-name` keep their text and refuse the host part of a socket path. The guard SHALL exit 1 for a socket path whose host is an RFC 1918 address, and for a socket path whose host is a name that ends in `.local`.

#### Scenario: A private address in a socket path

- **WHEN** `tests/test-private-data-scan.sh` runs its case `tcp-socket-private-address`, which writes `exec 3<>/$dev/tcp/$(ip 192 168 1 10)/80`
- **THEN** the case gets the exit code 1

#### Scenario: A name of a local network in a socket path

- **WHEN** `tests/test-private-data-scan.sh` runs its case `tcp-socket-local-name`, which writes `exec 3<>/$dev/tcp/printer.$local_tld/80`
- **THEN** the case gets the exit code 1
