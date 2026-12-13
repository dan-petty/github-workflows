# Design

## Decisions

- **Keep the four settings that the provider lacks and the `rulesets` key.** The spec `template-file-owners` requires the ruleset `main` to require each check of the answer `required_checks`, and the test reads `.rulesets[0]`.
- **Delete the hand-written schema.** The variable types of the module validate the input, so the schema repeats them and drifts.
- **Change the case `simple: the environment release` to assert that the render holds no `environments` key.** The provider owns the environment. The case still checks the release-flow render.
- **Replace the schema text of `templates/README.md` with a sentence that names the owner of each dropped setting.** The README then names no deleted file.
- **Prove the update with the existing update and recopy cases.** They render `v1.0.0`, run `copier update` to `v1.1.0`, and compare each file with the render of `v1.1.0`. Each case now also asserts that the file holds none of the four dropped keys.

## Rejected alternatives

- **Generate the schema from the GitHub OpenAPI description.** It adds a generator and a generated file to keep current, and repeats the types of the module.
- **Keep the schema.** The issue removes the file and its drift.
- **Drop the `rulesets` key with the provider-owned ruleset.** It breaks the spec requirement that the required checks are an answer, and the test cases `required` and `coverage`.
- **Keep every key.** It keeps the REST bodies that the provider owns.
- **Remove the environment case.** The case also checks the release-flow render, and removal loses that check.
