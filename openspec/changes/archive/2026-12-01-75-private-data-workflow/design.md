# Design

## Decisions
- **The config of the caller extends the shared rules.** This is the extension of gitleaks, and the depth allows no other order: the config of the caller, then the shared rules, then the default rules. The path `.workflow-source/.gitleaks.toml` is the folder of the checkout of each reusable workflow of this repository.
- **The input `gitleaks-config` names the config of the caller.** Empty selects the shared rules, as the input `kube-linter-config` of `k8s-validate.yml` does. A repository that keeps a `.gitleaks.toml` for another scan then gets the shared rules with no change.
- **The guard gives the config of a caller one private address before the scan.** gitleaks reports nothing when a config does not extend the shared rules, so the scan then passes with no rule for private data. The check reads no TOML: it asks gitleaks for the finding.
- **The shared rules skip `.workflow-source` at the root only.** The checkout of the guard replaces that folder, so the scan can hold no file of the repository there.
- **The infra path allowlists stay out of the shared rules.** They name build output of one repository, and no file of a checkout of CI matches them. A repository that needs one adds it in its own config.
- **The script reads `GITLEAKS_CONFIG`,** the variable that gitleaks itself reads for the same fact.
- **The hook has `language: unsupported_script`.** The script and the rules come from the clone of the hook, and gitleaks from the `PATH` of the repository.

## Rejected alternatives
- **The job reads `.gitleaks.toml` of the caller with no input.** A repository with a gitleaks config for another tool then fails, and a copy of the extension in that config breaks each run outside the job.
- **The script writes a config that extends the config of the caller.** The depth of gitleaks then drops the default rules, or the shared rules.
- **A composite action in place of a workflow.** The caller then chooses the runner, the permissions and the steps again, and no check has one name.
- **The official hook of gitleaks.** It takes one config, which each repository then copies, and adds no rule for the domains of the environment.
- **The action `gitleaks-action`.** It selects the gitleaks version itself, and adds no rule for `PRIVATE_DOMAINS`.
