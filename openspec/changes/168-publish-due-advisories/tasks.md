# Tasks

## 1. Select and publish the due advisories

Kind: behavior.

- [x] 1.1 Write `tests/test-publish-advisories.sh` and the lists of `tests/fixtures/advisories/`. The test fails first, because the script does not exist.
  - Verification: `$ tests/test-publish-advisories.sh`
- [x] 1.2 Write `scripts/publish-advisories.sh`: the selection run makes no request, and `--apply` sends one `PATCH` for each due draft, keeps the message of an HTTP 422, goes on, and exits 1 at the end.
  - Verification: `$ shellcheck scripts/publish-advisories.sh tests/test-publish-advisories.sh`

## 2. The workflow and the callers

Kind: behavior.

- [x] 2.1 Add the cases of the job `advisories` to `tests/test-repository-template.sh`. The test fails first.
  - Verification: `$ tests/test-repository-template.sh`
- [x] 2.2 Write `.github/workflows/advisories.yml`, add the job to `release-caller.yml` and to `release.yml.jinja`, and add the CI step and the filters for the new files.
  - Verification: `$ actionlint`
  - Verification: `$ zizmor --offline .github/`

## 3. Documents

Kind: documents.

- [x] 3.1 Add the section `advisories.yml` and the new rows to `README.md`, and the job to `templates/README.md`.
  - Verification: `$ git grep -n -F 'advisories.yml' -- README.md templates/README.md`
