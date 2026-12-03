## MODIFIED Requirements

### Requirement: The settings baseline requires the gate and the title check
The ruleset `main` of `github/repository.yaml` SHALL require the checks `CI gate` and `PR title / Semantic PR title`, each from the integration 15368 of GitHub Actions, and no other check.

#### Scenario: The ruleset of the repository
- **WHEN** the root `tf/github/dan-petty` of dan-petty/infra applies the ruleset `main` of the repository with the required checks of the baseline
- **THEN** the live check `GET /repos/dan-petty/github-workflows/rulesets/28268030` lists the contexts `CI gate` and `PR title / Semantic PR title`, and no other context
