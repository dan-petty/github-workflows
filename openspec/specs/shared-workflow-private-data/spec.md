# shared-workflow-private-data Specification

## Purpose

The reusable workflow `private-data.yml` gives each repository one job that scans its files for secrets and private data, with the shared rules and the gitleaks version of the release that the repository pins.

## Requirements

### Requirement: One job scans the files of the caller
The reusable workflow `private-data.yml` SHALL run one job with the name `Scan` on the repository of the caller. The job SHALL run `scripts/private-data-scan.sh dir .` of the commit of the workflow with the shared rules of `.gitleaks.toml` of that commit and gitleaks of its `mise.lock`. The job SHALL fail on a finding, SHALL ask for the permission `contents: read` only, and mise in the job SHALL read no config file of the caller.

#### Scenario: A repository with no finding
- **WHEN** a pull request of this repository runs the job `private-data` of `ci.yml`, which calls `./.github/workflows/private-data.yml`
- **THEN** the live check of the check runs of the head commit gives `Private-data guard / Scan` with the conclusion `success`

#### Scenario: The checkout of the guard
- **WHEN** `mise exec -- tests/test-private-data-scan.sh` scans a folder whose `.workflow-source` holds a private address
- **THEN** the case reports no finding

### Requirement: The caller passes the private domains by name
`private-data.yml` SHALL declare the optional secret `PRIVATE_DOMAINS`. The job SHALL refuse each domain of the secret and each subdomain of it. With no value, the job SHALL write a warning and run the other rules.

#### Scenario: A domain of the variable
- **WHEN** `mise exec -- tests/test-private-data-scan.sh` scans a subdomain of a domain of `PRIVATE_DOMAINS`
- **THEN** the case reports a finding of the rule `private-domain`

#### Scenario: No value
- **WHEN** `mise exec -- tests/test-private-data-scan.sh` scans a file with no `PRIVATE_DOMAINS`
- **THEN** the log says that the rule `private-domain` did not run

### Requirement: A caller extends the shared rules with its own config
`private-data.yml` SHALL declare the `string` input `gitleaks-config`, empty by default. With a value, the job SHALL run gitleaks with that file, and each rule and allowlist that the file adds SHALL apply with the shared rules. With no value, the job SHALL read no gitleaks config file of the caller. The guard SHALL exit 2 when the file does not exist, or when it does not give the rule `private-ipv4`.

#### Scenario: A config that adds a rule and an allowlist
- **WHEN** `mise exec -- tests/test-private-data-scan.sh` runs the guard with a config that extends `.workflow-source/.gitleaks.toml`
- **THEN** its allowlist admits a file, its rule refuses a file, and the shared rules, the default rules and the rule `private-domain` refuse their files

#### Scenario: A config that does not extend the shared rules
- **WHEN** `mise exec -- tests/test-private-data-scan.sh` runs the guard with a config that only sets `useDefault`
- **THEN** the guard exits 2 and names the config

#### Scenario: A config that does not exist
- **WHEN** `mise exec -- tests/test-private-data-scan.sh` runs the guard with `GITLEAKS_CONFIG` of a missing file
- **THEN** the guard exits 2 and names the file

### Requirement: A pre-commit hook runs the guard on the staged changes
`.pre-commit-hooks.yaml` SHALL declare the hook `private-data-guard`, which runs `scripts/private-data-scan.sh git --pre-commit --staged` with the shared rules of the checkout that holds the script.

#### Scenario: The manifest is valid
- **WHEN** `.venv/bin/pre-commit validate-manifest .pre-commit-hooks.yaml` runs
- **THEN** it exits 0

#### Scenario: A staged private address
- **WHEN** `pre-commit try-repo <this repository> private-data-guard` runs in a repository whose staged file holds a private address
- **THEN** the hook fails
