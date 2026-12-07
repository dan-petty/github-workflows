## ADDED Requirements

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
