# Design

## Decisions

- **Keep one rule in the shared preset.** Each repository that takes the answer `pages_workflow: true` gets the right owner with no step of its own.
- **Read the list of the test from the template.** The test then fails when the template gets a caller that the rule does not name.
- **Compare the two lists for equality.** A name in the rule that the template does not render leaves a pin with no owner.
- **Give a repository with its own file an exception in its own `.github/renovate.json`.** Renovate applies the rules of the repository after the rules of the preset, and the last match sets `enabled`.

## Rejected alternatives

- **A rule in each repository that renders `pages.yml`.** The template does not own `.github/renovate.json` after the first copy, so a person must remember the rule for each new Pages repository.
- **A condition on the answer in the preset.** A package rule of Renovate has no matcher for a value of `.copier-answers.yml`.
- **Let the copier update conflict.** Renovate cannot merge that pull request, so a person repairs each release.
