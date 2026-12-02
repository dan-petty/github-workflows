# Design

## Decisions
- **`container: image:` on each job.** A reusable workflow cannot give its image to a caller, so each job names the image. The tag with its digest is the format that the github-actions manager of Renovate updates.
- **One release stream.** The image line in a reusable workflow is covered by the rule `fix(deps):` of `.github/workflows/` other than `ci.yml`, so a new image makes a patch release and a caller gets the tools with the release.
- **The checkout `.workflow-source` stays where a job runs a script of this repository.** `private-data.yml`, `k8s-validate.yml` (Validate) and `opentofu.yml` check out the script and its config. `lint.yml` and `ansible.yml` need no such checkout. The check that `HEAD` equals `job.workflow_sha` leaves with the install steps, because the checkout of `ref: job.workflow_sha` gives that commit.
- **Run `lint.yml` with no actionlint option.** The actionlint of the image knows `ubuntu-26.04`, so the option `-ignore` and its comment leave.
- **The Renovate check is the published action.** The image has no validator, and the owner allows a maintained action for a standard task inside a library workflow. The action takes the latest validator, so a new Renovate release can fail a Renovate config that the last release accepted. That is the behavior of Renovate itself, so the job pins no version. A pin through `validator_version` needs a Renovate rule of a custom manager for one line.
- **`RENDERED` is `/tmp/rendered`** in the job `Validate`. A job `env` cannot read `runner.temp`, and the steps need one shared folder.
- **The test of the template drops the schema and Renovate checks.** The image holds neither check-jsonschema nor the validator. The action runs only in `lint.yml`, which checks the Renovate config of this repository, not the render of the template.
- **The fixture drops `check-tool`.** It tested that mise installed `gojq`, which no job installs now.

## Rejected alternatives
- **`uvx check-jsonschema` and `npx` in `ci.yml`.** Each is a package install in a workflow, which the owner rule refuses.
- **Add check-jsonschema and the Renovate validator to devtools.** The owner rule: do not add tools to devtools to avoid an action. check-jsonschema has no action for a standard task here.
- **The Python of the `ansible-lint` environment of the image for `jsonschema`.** It uses a private path of the image.
- **A composite action that holds the image.** The owner refuses a wrapper-only composite action.
- **The short form `container: <image>`.** The owner asked for `container: image:`, and the long form leaves room for `options` and `credentials`.
- **A second Renovate rule for the image.** The github-actions manager reads `container:`, so the existing rule covers it.
