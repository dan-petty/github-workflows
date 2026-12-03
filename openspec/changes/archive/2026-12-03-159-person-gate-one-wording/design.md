# Design

## Decisions

- **Keep the prefix `Pending a person:` and list 7 steps.**: devops-cli writes the prefix and ADR 0010 names it. The 7 steps are the merge of a pull request outside homelab, seeing a secret value, physical work on hardware, a release, the rotation of an exposed credential or one that needs a login at a provider, a risk accepted beyond the 14-day ignore limit, and an edit of config.yaml.
- **Use 1 retry in every file.**: SECURITY.md of devops-cli (Agent steps) gives 1 retry, then stop.
- **Name the second agent "a second agent in a separate session".**: A reviewer in the session of the first agent does not check the work with fresh eyes.
- **Let an agent do the credential step of the release message, and a person start the release.**: `--only 5,6` writes the variable and seals the stored key and prints none of it. The run of the job again can create the tag and the GitHub release, which a person keeps.
- **Write the person-gate sentence of `AGENTS.md` from the same list.**: The sentence equals the one in the `AGENTS.md.j2` of devops-cli, except the link of the rule.

## Rejected alternatives

- **Restrict the run of the release job again to the release pull request.**: The workflow has no input for it, and release-please creates the release in the same run. A new input is a breaking change for each caller.
- **Add a check that compares the retry limit of each file.**: The files are prose. The review comment of the second agent covers the comparison.
