## MODIFIED Requirements

### Requirement: The template source is not a render of the template
The repository SHALL hold no `.copier-answers.yml`. Its callers `.github/workflows/pr-title-caller.yml` and `.github/workflows/release-caller.yml` SHALL call the reusable workflows of the same commit with `uses: $/.github/workflows/<workflow>.yml`, and no workflow of the repository SHALL pin a release of the repository.

#### Scenario: No answers file and no pin of the repository
- **WHEN** `git ls-files .copier-answers.yml` and `grep -rnE '^[^#]*uses: dan-petty/github-workflows/' .github/workflows/` run in the repository
- **THEN** both print nothing, and `actionlint` and `zizmor --offline .github/workflows/` exit 0

#### Scenario: The title check keeps its name
- **WHEN** a pull request into `main` opens
- **THEN** the live check of the check runs of its head commit, `GET /repos/dan-petty/github-workflows/commits/<sha>/check-runs`, gives the check `PR title / Semantic PR title`

## ADDED Requirements

### Requirement: The zizmor settings hold no self-repository ignore
`.github/zizmor.yml` SHALL hold no rule `self-repository` and no ignore entry for it. Each call of a workflow of this repository SHALL use the form `$/.github/workflows/<workflow>.yml`, and the rendered release caller SHALL hold no comment `zizmor: ignore[self-repository]`.

#### Scenario: The settings hold no ignore
- **WHEN** `yq -e '(.rules // {}) | has("self-repository") | not' .github/zizmor.yml` runs in the devtools image
- **THEN** the command exits 0 and prints `true`

#### Scenario: The checks accept the form
- **WHEN** `actionlint` and `zizmor --offline .github/` run in the devtools image
- **THEN** both commands exit 0, and zizmor reports no finding of the rule `self-repository`
