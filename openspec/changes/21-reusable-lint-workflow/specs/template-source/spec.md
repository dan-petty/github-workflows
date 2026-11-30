## MODIFIED Requirements

### Requirement: The template source is not a render of the template
The repository SHALL hold no `.copier-answers.yml`. Its callers `.github/workflows/pr-title-caller.yml` and `.github/workflows/release-caller.yml` SHALL call the reusable workflows of the same commit with `uses: ./.github/workflows/<workflow>.yml`, and no workflow of the repository SHALL pin a release of the repository.

#### Scenario: No answers file and no pin of the repository
- **WHEN** `git ls-files .copier-answers.yml` and `grep -rnE '^[^#]*uses: dan-petty/github-workflows/' .github/workflows/` run in the repository
- **THEN** both print nothing, and `mise exec -- actionlint` and `mise exec -- zizmor --offline .github/workflows/` exit 0

#### Scenario: The title check keeps its name
- **WHEN** a pull request into `main` opens
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives the check `PR title / Semantic PR title`
