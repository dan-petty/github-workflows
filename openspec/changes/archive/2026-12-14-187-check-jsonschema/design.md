# Design

## Decisions

- **Use `check-jsonschema` from the pinned devtools image.** It validates a JSON file against the schema of `--schemafile`. The image holds it, so the test installs nothing (AGENTS.md rule 7).
- **Take the schema URL of the config from the `$schema` key of the render.** The test reads it with `yq -r '."$schema"'`, so the test holds no release-please URL and no version.
- **Derive the schema URL of the manifest from the config URL.** The test replaces the last segment `config.json` with `manifest.json`. The manifest has no `$schema` key, and release-please reads the manifest as a mapping of path to version, so a key of that name would be a wrong version.
- **Run the checks in the existing job `template`.** That job already renders the three release types in the pinned image, and its path filter already covers the test file.
- **Check only the renders with `release_flow=true`.** A render without the release flow has no release-please file.
- **Expect one failure.** A copy of the config with `"release-type": 5` must fail the check, so the check cannot pass for each input.

## Rejected alternatives

- **A validator written in the test script.** It keeps a copy of each key and type of release-please, and it costs more to keep than to use the tool.
- **`ajv-cli` through `npx`.** It needs a package install in the workflow, which AGENTS.md rule 7 forbids.
- **A `$schema` key in the rendered manifest.** release-please reads each key of the manifest as a path with a version.
- **The manifest schema URL written in the test.** The test would hold a copy of a release-please URL, which the issue forbids.
- **A new job in `ci.yml`.** It pulls the image again and adds one entry to the needs and the allowed skips of the gate.
- **A skip of the check when the file is absent.** A skip hides a missing release-please file in a render that must hold it.
