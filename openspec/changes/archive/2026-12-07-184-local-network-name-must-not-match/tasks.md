# Tasks

## 1. Refuse a host name of a local network in source code

Kind: behavior. Reads: `.gitleaks.toml`, `tests/test-private-data-scan.sh`, `scripts/private-data-scan.sh`, `openspec/changes/184-local-network-name-must-not-match/specs/shared-workflow-private-data/spec.md`, `openspec/changes/184-local-network-name-must-not-match/design.md`. Changes: `tests/test-private-data-scan.sh`, `.gitleaks.toml`.

- [x] 1.1 In `tests/test-private-data-scan.sh`, add `upper_local=LOCAL` after the line `local_tld=local`, give the helper `expect` the optional file name, add the sentence of the header comment, and add the 11 cases and the 1 `expect_log` case of the block below. Change no other line of the script, so the 48 present cases keep their call and their expected exit code:

  The header comment, lines 3-7, reads as these 6 lines, with the sentence `A case of source code writes a .py file, which the rule local-network-name-code scans.` added to the 3rd and 4th line:

  ```text
  # Each case writes one temporary file and checks the exit code of `gitleaks dir` on it: 1 when the
  # guard must refuse the file, 0 when it must admit it. A case of source code writes a .py file, which
  # the rule local-network-name-code scans. The cases of a caller config run in a folder that looks as
  # the checkout of a caller of private-data.yml: the config of the caller, and the shared rules in
  # .workflow-source. The cases build each private value at run time, so this file holds no value that
  # the guard refuses. Run it with `tests/test-private-data-scan.sh`.
  ```

  The helper `expect` reads as these 18 lines, with the comment above it:

  ```bash
  # expect WANT NAME CONTENT [DOMAINS] [FILE]: scan the file FILE of a folder that holds CONTENT, with
  # PRIVATE_DOMAINS set to DOMAINS, and compare the exit code with WANT. FILE is file.txt when the call
  # names none.
  expect() {
    local want="$1" name="$2" content="$3" domains="${4-}" file="${5:-file.txt}" got=0
    local dir="$work/$name"
    cases=$((cases + 1))
    mkdir -p "$dir"
    printf '%s\n' "$content" >"$dir/$file"
    PRIVATE_DOMAINS="$domains" GITHUB_ACTIONS='' "$scan" dir "$dir" >"$dir.log" 2>&1 || got=$?
    if [ "$got" -eq "$want" ]; then
      echo "ok   $name"
    else
      echo "FAIL $name: exit $got, want $want"
      sed 's/^/     /' "$dir.log"
      failures=$((failures + 1))
    fi
  }
  ```

  The new cases go after the line `expect 0 local-file-name "file: mise.$local_tld.toml"`, as these 14 lines. Each value of a case is built from `$lan`, `$local_tld` or `$upper_local`, so this file holds no value that the guard refuses:

  ```bash
  # Source code: the rule local-network-name-code refuses a host name of a local network after a quote,
  # // or @, and the rule local-network-name skips the file, so an attribute of the same form passes.
  expect 1 code-local-in-string "host = \"nas.$local_tld\"" "" code.py
  expect 1 code-lan-in-url "url = \"http://printer.$lan:8080/\"" "" code.py
  expect 1 code-local-in-address "mail = \"admin@nas.$local_tld\"" "" code.py
  expect 1 code-local-upper "host = \"NAS.$upper_local\"" "" code.py
  expect 0 code-local-call "threading.$local_tld()" "" code.py
  expect 0 code-local-attribute "self.$local_tld / path" "" code.py
  expect 0 code-local-key "pins.$local_tld:" "" code.py
  expect 0 code-local-version "version.$local_tld" "" code.py
  expect 0 code-local-enum "TrialReason.$upper_local" "" code.py
  expect 0 code-cluster-local "url = \"http://web.default.svc.cluster.$local_tld:8080\"" "" code.py
  expect 0 code-comment "# printer.$lan" "" code.py
  expect_log code-local-in-string "local-network-name-code"
  ```

  The script then holds 60 cases in place of 48. The case `code-comment` holds the limit of the change: a host name of a comment passes in a source code file. The case `expect_log` proves that the rule `local-network-name-code` refuses the value of the case `code-local-in-string`.
  - Verification: `$ tests/test-private-data-scan.sh` prints `53 of 60 cases passed` before 1.2, with a `FAIL` line for each of the 6 cases `code-local-call`, `code-local-attribute`, `code-local-key`, `code-local-version`, `code-local-enum` and `code-comment`, and for the case `code-local-in-string log`
  - Verification: `$ shellcheck tests/test-private-data-scan.sh` exits 0
  - Verification: `$ grep -c 'upper_local=LOCAL' tests/test-private-data-scan.sh` prints `1`
- [x] 1.2 In `.gitleaks.toml`, add a rule allowlist `[[rules.allowlists]]` with `paths` to the rule `local-network-name`, and add the rule `local-network-name-code` with its `path`, its anchored `regex`, its `secretGroup` and the allowlist of the `cluster.local` domain. Keep the `regex` and the `secretGroup` of the rule `local-network-name` as they are, keep its allowlist of `cluster.local`, and add the new rule after that allowlist, before the rule `device-path`. The block of the rule `local-network-name` then reads as these 27 lines, from its `[[rules]]` line to the line before `[[rules]]` of `device-path`, and each continuation line of a `"""` description starts in the first column, as the present ones do:

  ```toml
  [[rules]]
  id = "local-network-name"
  description = "A host name of a local network: a name that ends in .lan or .local"
  regex = '''(?i)(?:^|[^a-z0-9_.-])((?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+(?:lan|local))(?:[^a-z0-9_.-]|\.[^a-z0-9]|\.$|$)'''
  secretGroup = 1

  [[rules.allowlists]]
  description = """A source code file, which the rule local-network-name-code scans instead: the text of \
  a program holds an attribute that ends in lan or local, such as a module attribute or an enum member"""
  paths = ['''(?i)\.(?:py|pyi|js|jsx|mjs|cjs|ts|tsx|go|rs|rb|java|kt|cs|php|swift)$''']

  [[rules.allowlists]]
  description = "The default DNS domain of a Kubernetes cluster, which names no local network"
  regexes = ['''(?i)(?:^|\.)cluster\.local$''']

  [[rules]]
  id = "local-network-name-code"
  description = """A host name of a local network in a source code file: a name that ends in .lan or \
  .local after a quote, // or @. A host name in a comment or a docstring that no such character \
  precedes passes, because the rule local-network-name skips the file"""
  path = '''(?i)\.(?:py|pyi|js|jsx|mjs|cjs|ts|tsx|go|rs|rb|java|kt|cs|php|swift)$'''
  regex = '''(?i)(?:["']|//|@)((?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+(?:lan|local))(?:[^a-z0-9_.-]|\.[^a-z0-9]|\.$|$)'''
  secretGroup = 1

  [[rules.allowlists]]
  description = "The default DNS domain of a Kubernetes cluster, which names no local network"
  regexes = ['''(?i)(?:^|\.)cluster\.local$''']
  ```

  The `path` of the new rule and the `paths` of the new allowlist hold the same pattern, so a file takes one rule only. The anchor `(?:["']|//|@)` keeps a host name of a string, a URL or an address refused, and it admits an attribute access. Then change the last sentence of the header comment, lines 8-10, to these 3 lines, because the file holds a second path allowlist:

  ```text
  # tests/test-private-data-scan.sh holds a case for each rule and each allowlist entry of a rule. The
  # path allowlists below skip only tool output, the checkout of the guard, and the source code files
  # that the rule local-network-name-code scans in place of the rule local-network-name.
  ```
  - Verification: `$ tests/test-private-data-scan.sh` exits 0 and prints `60 of 60 cases passed`
  - Verification: `$ grep -n 'id = "local-network-name-code"' .gitleaks.toml` prints 1 line
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0 and prints the line `no leaks found`
  - Verification: `$ python3 -c 'import tomllib; tomllib.load(open(".gitleaks.toml", "rb"))'` exits 0

## 2. Document the code rule and its limit in README

Kind: documents. Reads: `README.md`, `.gitleaks.toml`, `tests/test-private-data-scan.sh`. Changes: `README.md`.

- [x] 2.1 In `README.md`, add one paragraph to the section "Private-data guard", after the paragraph that names the workflow `private-data.yml` and the hook `private-data-guard`, and before the paragraph that starts `The guard also refuses each domain`, as these 8 lines:

  ```text
  The rule `local-network-name` refuses a name that ends in `.lan` or `.local` in each file except the
  source code files that the rule `local-network-name-code` scans: `.py`, `.pyi`, `.js`, `.jsx`,
  `.mjs`, `.cjs`, `.ts`, `.tsx`, `.go`, `.rs`, `.rb`, `.java`, `.kt`, `.cs`, `.php` and `.swift`. That
  rule refuses the name only when a quote, `//` or `@` directly precedes it, so an attribute whose last
  name is `local`, such as a module attribute or an enum member, passes, and a host name in a string, a
  URL or an address still fails. The limit: in a source code file, a host name in a comment or a
  docstring that no quote, `//` or `@` directly precedes passes, so a review reads a new host name that
  such a comment holds.
  ```

  Change no other line of the section, and write no value that the guard refuses: name the attribute and the host name by their shape, not with a name of a local network.
  - Verification: `$ grep -n 'local-network-name-code' README.md` prints 1 line, and it is in the section "Private-data guard"
  - Verification: `$ grep -ni 'docstring' README.md` prints 1 line, the limit of the rule
  - Verification: `$ scripts/private-data-scan.sh dir .` exits 0 and prints the line `no leaks found`

## Criteria

- Group 1: `.gitleaks.toml` holds the rule `local-network-name-code` with its rule `path` and the allowlist of `cluster.local`, and the rule `local-network-name` holds a rule allowlist with the same `paths`. The script holds the 11 cases and the 1 `expect_log` case, prints `60 of 60 cases passed`, and each of the 48 present cases keeps its expected exit code. The guard of this repository exits 0.
- Group 2: README, "Private-data guard", names the rule `local-network-name-code`, the source code files, the anchor and the limit for a comment and a docstring of a source code file.
- The 5 scenarios of `openspec/changes/184-local-network-name-must-not-match/specs/shared-workflow-private-data/spec.md` hold: each named case of `tests/test-private-data-scan.sh` gets its exit code, and the log of the case `code-local-in-string` names the rule `local-network-name-code`.

## Workflow follow-up

- Pending an agent: after the merge, run `tests/test-private-data-scan.sh` on `main` and post one comment with its last line, which must be `60 of 60 cases passed`, and the number of lines that start `FAIL`, which must be 0.
- Pending an agent: after the merge, run `scripts/private-data-scan.sh dir .` on `main` and post one comment with its exit status and its last line, which must be 0 and `no leaks found`.
- Pending an agent: after the merge, run `git clone --quiet https://github.com/dan-petty/devops-cli /tmp/184-devops-cli`, then `git -C /tmp/184-devops-cli checkout --quiet f79fcb4ca`, then `rm -rf /tmp/184-devops-cli-src && mkdir -p /tmp/184-devops-cli-src && git -C /tmp/184-devops-cli archive f79fcb4ca src/ | tar -x -C /tmp/184-devops-cli-src`, then `gitleaks dir /tmp/184-devops-cli-src --config .gitleaks.toml --report-format json --report-path /tmp/184-devops-cli.json`, and post one comment with the number of findings of the rules `local-network-name` and `local-network-name-code`, which must be 11, and the number of findings of these rules whose value is the attribute form of the 5 cases `code-local-call`, `code-local-attribute`, `code-local-key`, `code-local-version` and `code-local-enum`, which must be 0. The issue gives 11 findings in place of 25. The run needs network access and a clone of dan-petty/devops-cli; after 1 failed retry the agent posts the evidence in one comment, and the 5 cases of group 1 hold each form of the issue offline.
- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
