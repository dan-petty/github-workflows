## MODIFIED Requirements

### Requirement: Each file of the template has one owner
The template SHALL own each file that it renders, except these files of `_skip_if_exists`, which the repository owns after the first copy: `.github/renovate.json`, `.pre-commit-config.yaml`, `.devops/project.toml`, `version.txt`, `.release-please-manifest.json` and `release-please-config.json`. `copier update` and `copier recopy --overwrite` SHALL render each file of the template at the target tag, keep each file of the repository, and write no conflict.

#### Scenario: A copier update of a repository with its own content
- **WHEN** a render of `v1.0.0` holds its own content in the six files of the repository, such as `draft` and `force-tag-creation` in `release-please-config.json`, the tag `v1.1.0` changes each file of the template, and `copier update --skip-answered --defaults --vcs-ref v1.1.0` runs
- **THEN** `mise exec -- tests/test-repository-template.sh` finds no conflict, no change in the six files, each other file equal to a render of `v1.1.0`, and each caller pinned to the commit of `v1.1.0`

#### Scenario: The re-adoption of a repository with changed template files
- **WHEN** the same repository also holds a label, a comment and caller pins of another release that the template does not render, and `copier recopy --skip-answered --defaults --overwrite --vcs-ref v1.1.0` runs
- **THEN** `mise exec -- tests/test-repository-template.sh` finds no conflict, no change in the six files, and each other file equal to a render of `v1.1.0`
