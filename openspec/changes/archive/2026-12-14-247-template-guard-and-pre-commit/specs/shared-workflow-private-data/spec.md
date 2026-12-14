## ADDED Requirements

### Requirement: Public cloud metadata, container default CIDRs and `/dev/fuse` are allowlisted
The shared `.gitleaks.toml` SHALL allowlist `169.254.169.254` and `169.254.169.254/32` in `link-local-ipv4`, `10.88.0.0/16` and `10.244.0.0/16` in `private-ipv4`, and `/dev/fuse` in `device-path`, while continuing to refuse host addresses inside those subnets, other link-local addresses, and device names that only start with `/dev/fuse`.

#### Scenario: Public defaults pass the guard
- **WHEN** `tests/test-private-data-scan.sh` scans files containing `169.254.169.254/32`, `169.254.169.254`, `10.88.0.0/16`, `10.244.0.0/16` and `/dev/fuse`
- **THEN** each case exits 0

#### Scenario: Nearby private addresses and non-pseudo devices fail the guard
- **WHEN** `tests/test-private-data-scan.sh` scans files containing a host address inside the Podman or AKS Overlay subnets, a non-metadata link-local address, or a device name with a trailing suffix after the FUSE pseudo-device name
- **THEN** each case exits 1

### Requirement: The repository template passes `gitleaks-config` when answered
`copier.yml` SHALL declare `gitleaks_config` (`type: str`, default `""`), omitted from `.copier-answers.yml` when empty. When non-empty, `templates/repository/.github/workflows/private-data.yml.jinja` SHALL validate that the path is a safe relative path with no leading `/`, no `..` segment and no whitespace, and SHALL pass `gitleaks-config: <path>` under `with:`.

#### Scenario: Default render omits `gitleaks-config`
- **WHEN** `tests/test-repository-template.sh` renders the template with defaults
- **THEN** `.github/workflows/private-data.yml` passes no `gitleaks-config` input and `.copier-answers.yml` holds no `gitleaks_config` key

#### Scenario: Custom config path renders and survives update
- **WHEN** `tests/test-repository-template.sh` renders the template with `gitleaks_config=.gitleaks.toml` and runs `copier update`
- **THEN** `.github/workflows/private-data.yml` passes `gitleaks-config: .gitleaks.toml` and passes `actionlint`

#### Scenario: Unsafe `gitleaks_config` fails the render
- **WHEN** `tests/test-repository-template.sh` runs `copier copy` or `copier recopy` with an absolute path, parent traversal or whitespace in `gitleaks_config`
- **THEN** Copier exits non-zero with a message naming `The answer gitleaks_config `
