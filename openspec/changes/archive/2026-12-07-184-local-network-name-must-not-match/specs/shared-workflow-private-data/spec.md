## ADDED Requirements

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
