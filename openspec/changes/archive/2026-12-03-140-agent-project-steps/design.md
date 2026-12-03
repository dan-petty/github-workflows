# Design

## Decisions

- **Keep the prefix `Pending a person:` and narrow it to 4 reasons.**: devops-cli writes the prefix in `src/devops_cli/lang/en/messages.py` and ADR 0010 names it. A new prefix would need a change of devops-cli in the same release. The owner keeps 4 kinds of steps with a person. They are hardware work, a secret value that an agent sees, a login at a provider, and a merge for a person.
- **Use the same words for each step in every file.**: The review after an action is "a second agent compares ... in one comment". A failed review gives "after 2 failed retries the first agent stops and comments the evidence".
- **Give the release credentials to `devops repos onboard <repo> --confirm --only 5,6`.**: Row 6 seals the stored key and prints none of it (`docs/repos/onboard.md` of devops-cli). The next run of the job reads with the key, so a bad key fails before any release.
- **Name the OpenTofu root in the scenario of the ruleset, and no actor.**: ADR 0041 of devops-cli gives the `main` ruleset of each repository to `tf/github/dan-petty`. `devops tf converge` allows only one fixed change today (`CONST_TF_CONVERGE_ALLOWED_CHANGES` of devops-cli), so the scenario does not claim that an agent applies it.

## Rejected alternatives

- **Rename the prefix to `Pending an agent:` or remove it.**: devops-cli writes and reads `Pending a person:`, and the owner still keeps 4 kinds of steps with a person.
- **Let an agent apply the ruleset with `devops repos onboard --confirm --only 10`.**: For a repository setting, the owner direction names `devops tf` (ADR 0046). `devops tf converge` refuses this change today.
- **Let an agent set `PRIVATE_DOMAINS` in `scripts/private-data-scan.sh`.**: The value is a list of private domains. No command seals it from a store, so the agent would see it.
- **Give the completion of a publication in `templates/README.md` to an agent.**: Agents never touch the release pull request or its label. This is an owner rule of 2026-10-23.
- **Change the trivy ignore text of `k8s-validate.yml`, `opentofu.yml` and `scripts/opentofu-check.sh`.**: An ignore entry and the owner decision on it stay with the owner (SECURITY.md of devops-cli).
- **Add a check that compares the scope labels with the scopes of the title caller.**: Issue #140 asks for the text of the instructions. The review comment of the second agent covers the comparison.
