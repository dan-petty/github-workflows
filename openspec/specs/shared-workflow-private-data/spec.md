# shared-workflow-private-data Specification

## Purpose

The reusable workflow `private-data.yml` gives each repository one job that scans its files for secrets and private data, with the shared rules and the gitleaks version of the release that the repository pins.

## Requirements

### Requirement: One job scans the files of the caller
The reusable workflow `private-data.yml` SHALL run one job with the name `Scan` on the repository of the caller, in a container with the devtools image. The job SHALL run `scripts/private-data-scan.sh dir .` of the commit of the workflow with the shared rules of `.gitleaks.toml` of that commit and the gitleaks of the image. The job SHALL fail on a finding, and SHALL ask for the permission `contents: read` only.

#### Scenario: A repository with no finding
- **WHEN** a pull request of this repository runs the job `private-data` of `ci.yml`, which calls `$/.github/workflows/private-data.yml`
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

### Requirement: The data folder of devops-cli is skipped

The shared rules SHALL skip each file under `.data/` at the root of the scanned folder, because a command of devops-cli writes its cache there and `.gitignore` lists the folder. The shared rules SHALL keep scanning the same value in each other folder, also in a `.data` folder below the root. `.gitignore` of this repository SHALL list `.data/`.

#### Scenario: A cache file with a refused value

- **WHEN** `tests/test-private-data-scan.sh` runs its case `data-folder`, which writes a private address and a token in files under `.data/` and scans the folder with `dir .`
- **THEN** the case gets the exit code 0

#### Scenario: The same value in another folder

- **WHEN** `tests/test-private-data-scan.sh` runs its cases `data-folder-control` and `data-folder-nested`, which write the same address in `cache/llm/` and in `src/.data/`
- **THEN** each case gets the exit code 1

#### Scenario: A checkout that holds the data folder

- **WHEN** a person writes `.data/cache/llm/example.json` in a clone and runs `git status --short`
- **THEN** the output lists no path under `.data/`

### Requirement: Pull request scans the new commits for secrets
The reusable workflow `private-data.yml` SHALL scan the commits from the base branch to the head with `scripts/private-data-scan.sh git --log-opts=<base>..<head>` in a run for a pull request, because a hook that reads only staged changes finds nothing in a pull request run. The job SHALL fetch the history that the range needs, and SHALL fail on a finding.

#### Scenario: A secret in an earlier commit of the range
- **WHEN** `tests/test-private-data-scan.sh` runs `scripts/private-data-scan.sh git --log-opts=<base>..<head>` on a repository whose first new commit adds a private address and whose last commit removes it
- **THEN** the case reports a finding

#### Scenario: A range with no finding
- **WHEN** `tests/test-private-data-scan.sh` runs the same command on a range of clean commits
- **THEN** the case reports no finding

#### Scenario: A secret in a new commit fails the pull request check
- **WHEN** a live check adds a test secret in a commit of a pull request of a rendered template repository
- **THEN** the job `private-data` fails and names the secret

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

### Requirement: The repository template excludes `private-data.yml` when `private_data_workflow` is false
`copier.yml` SHALL declare `private_data_workflow` (`type: bool`, default `true`), omitted from `.copier-answers.yml` when `true`. When `false`, `_exclude` SHALL omit `.github/workflows/private-data.yml` from the render. A missing `private_data_workflow`, as in the old render of `copier update` from a release before the question, SHALL keep the file.

#### Scenario: Default render keeps `private-data.yml` and omits the key
- **WHEN** `tests/test-repository-template.sh` renders the template with defaults
- **THEN** `.github/workflows/private-data.yml` exists and `.copier-answers.yml` holds no `private_data_workflow` key

#### Scenario: Setting `private_data_workflow` to false omits `private-data.yml`
- **WHEN** `tests/test-repository-template.sh` renders the template with `private_data_workflow=false`
- **THEN** `.github/workflows/private-data.yml` is absent and the remaining workflows pass `actionlint`

#### Scenario: An update from a release before the question
- **WHEN** `tests/test-repository-template.sh` renders a release with no question `private_data_workflow` and updates it to the next release with `copier update --skip-answered --defaults`
- **THEN** `.github/workflows/private-data.yml` holds no conflict marker and no `.rej` file exists
