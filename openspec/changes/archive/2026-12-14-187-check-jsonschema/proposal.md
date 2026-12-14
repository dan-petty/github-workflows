# Proposal: #187

## Why

The template renders `release-please-config.json` and `.release-please-manifest.json` with no schema check (#187). A wrong key or type reaches each consumer, and release-please reports the error only when it reads the file. The pinned devtools image now holds `check-jsonschema`, so the template test can validate both files.

## What Changes

- Add 7 cases to `tests/test-repository-template.sh`: for each release type simple, python and node, `check-jsonschema` validates the rendered config and the rendered manifest. One more case expects `check-jsonschema` to fail for a copy of the config with `"release-type": 5`.
- Take the schema URL of the config from the `$schema` key of the render. Derive the schema URL of the manifest from it: `config.json` becomes `manifest.json`. The test holds no release-please URL and no version.
- Name the new checks in the header comment of the test, in the comment of the step of the job `template` in `.github/workflows/ci.yml`, and in the section "Test" of `templates/README.md`.
- The change alters no behavior that a consumer observes: it adds test cases and comments, so it carries no spec delta and sets `skip_specs: true`.
- The change fits one pull request.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None.

## Impact

- Code: `tests/test-repository-template.sh`, `.github/workflows/ci.yml` (one comment), `templates/README.md`.
- The job `template` fetches two schemas from `raw.githubusercontent.com` for each release type. It already needs the network for Copier.

## Feasibility

- `check-jsonschema --version` in the pinned image `ghcr.io/dan-petty/devtools:1.14.0` of `.github/workflows/ci.yml` prints `check-jsonschema, version 0.40.0`.
- `https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json` and `.../manifest.json` both answer HTTP 200.
- The render of each release type passes both checks, and the copy with `"release-type": 5` fails.
- `tests/test-repository-template.sh` prints 7 lines `ok .*check-jsonschema`.

## Existing Tool Considered

`check-jsonschema` (https://check-jsonschema.readthedocs.io/) validates a JSON file against the schema that `--schemafile` names. It is in the pinned devtools image, so the change installs nothing and builds no validator. The cost to build a validator of the release-please keys and types is more than the cost to call the tool, and a copy of the keys would drift from upstream. The change deletes no internal code.
