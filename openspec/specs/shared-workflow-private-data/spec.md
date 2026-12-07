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

### Requirement: A host name of a local network in source code is refused after an anchor

`.gitleaks.toml` SHALL define the rule `local-network-name-code`, with a rule `path` that matches the source code files `(?i)\.(?:py|pyi|js|jsx|mjs|cjs|ts|tsx|go|rs|rb|java|kt|cs|php|swift)$`. The rule SHALL refuse a name that ends in `.lan` or `.local` only when a `"`, `'`, `//` or `@` directly precedes it, with the case-insensitive name pattern of the rule `local-network-name`, and SHALL carry the allowlist of the `cluster.local` domain.

#### Scenario: A host name in a string, a URL or an address

- **WHEN** `tests/test-private-data-scan.sh` runs its cases `code-local-in-string`, `code-lan-in-url`, `code-local-in-address` and `code-local-upper`, which write a `.py` file whose content is a `.local` host name in a string, a URL with a `.lan` host and a port, an address of `admin@` with a `.local` host, and an upper-case `.LOCAL` host in a string
- **THEN** each case gets the exit code 1, and the log of the case `code-local-in-string` names the rule `local-network-name-code`

#### Scenario: An attribute of source code and the cluster domain

- **WHEN** `tests/test-private-data-scan.sh` runs its cases `code-local-call`, `code-local-attribute`, `code-local-key`, `code-local-version`, `code-local-enum` and `code-cluster-local`, which write a `.py` file whose content is `threading.$local_tld()`, `self.$local_tld / path`, `pins.$local_tld:`, `version.$local_tld`, `TrialReason.$upper_local` and a URL of the `cluster.local` domain
- **THEN** each case gets the exit code 0

#### Scenario: The limit of a comment and a docstring

- **WHEN** `tests/test-private-data-scan.sh` runs its case `code-comment`, which writes a `.py` file whose content is a host name of a local network in a comment, with no quote, `//` or `@` before it
- **THEN** the case gets the exit code 0

### Requirement: The text rule scans no source code file

The rule `local-network-name` SHALL carry a rule allowlist `[[rules.allowlists]]` whose `paths` match the same source code files, so a source code file is refused by the rule `local-network-name-code` only, and each other file keeps the full rule.

#### Scenario: A source code file and a text file

- **WHEN** `tests/test-private-data-scan.sh` runs its case `code-local-call`, which writes `threading.$local_tld()` in a `file.py`, and its case `lan-name`, which writes a host name of a local network in a `file.txt`
- **THEN** the case of the `.py` file gets the exit code 0, which only the rule allowlist gives because the rule `local-network-name` refuses that value in a `.txt` file, and the case of the `.txt` file gets the exit code 1

#### Scenario: The cluster domain of a text file

- **WHEN** `tests/test-private-data-scan.sh` runs its case `cluster-local`, which writes a URL of the `cluster.local` domain in a `file.txt`
- **THEN** the case gets the exit code 0
