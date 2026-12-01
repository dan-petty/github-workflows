# Proposal: call a publish workflow of the repository after a release

## Why
The template owns `.github/workflows/release.yml` and renders a caller of the reusable release workflow (#48). A repository that publishes files after a release must change that file, so each `copier update` conflicts in it. `release-please-config.json` is also a file of the template, so `copier recopy --overwrite` removes keys of the repository, such as `draft` and `force-tag-creation`. The reusable release workflow gives no commit of the release, and a run for a later commit can create the release. This change is the library part of design B of dan-petty/devops-cli#7980.

## What Changes
- The reusable workflow `release.yml` gets the output `sha`, the commit of the release that the run created.
- The new question `release_publish_permissions` of `copier.yml`: a YAML mapping of a permission to `read`, `write` or `none`, with the default `{}`, asked with the release flow. The render fails for each other form, also for a stored answer.
- With a mapping that is not empty, the rendered `release.yml` holds the job `publish`. It calls `.github/workflows/publish.yml` of the repository with these permissions, only in a run that creates a release, also when the release job then fails, with the inputs `tag-name` and `sha`, and passes no secret. The template renders no `publish.yml`.
- The answers file leaves out the default `{}`, so a repository without the answer renders the same files.
- `release-please-config.json` goes into `_skip_if_exists`: the repository owns it after the first copy.
- `tests/test-repository-template.sh` checks the call, the output, the owner of the config, the refusals and a stored answer that the template refuses. The CI job `Repository template` also installs zizmor.
- `README.md` and `templates/README.md` describe the output, the answer, the contract of `publish.yml` and the owner of the config.

## Capabilities
- `shared-workflow-release` (new): the requirement "The release workflow gives the commit of the release".
- `template-publish-call` (new): the requirements "The answer renders the call of the publish workflow", "The call runs for each release that the run reports", "The default answer adds nothing" and "The render fails for publish permissions that it cannot render".
- `template-file-owners` (modified): "Each file of the template has one owner" also names `release-please-config.json`.
- `template-workflow-pins` (modified): the pin rule is for each caller of a workflow of this repository, not for the local call of `publish.yml`.

## Impact
- A new question with a default: `copier update --skip-answered --defaults` of a rendered repository changes only the tag and the pins, as for each release. The change is not breaking, and its type is `feat`.
- A repository takes the call with the answer and `publish.yml` in one pull request.
- The call runs only for the release of the root package `.` of `release-please-config.json`.
- A later change of the release-please config of the template, or of the answer `release_type`, no longer reaches the `release-please-config.json` of a repository. The repository changes the file.
- A `copier update --skip-answered` without `--defaults` asks the new question in a repository that has no answer, because its answers file holds no key. Renovate gives `--defaults`.
- The change fits one pull request.

## Feasibility
Confirmed on 2026-12-01.
- `googleapis/release-please-action` at 45996ed (v5.0.0), `src/index.ts`: each key of the release of the root package is an output, also `sha`. release-please 17.6.0, `src/github-api.ts`: `sha` is the `target_commitish` of the new release, which it sets to the commit of the release pull request. Live: the releases v0.265.4 and v0.266.0 of dan-petty/devops-cli give a `target_commitish` equal to the commit of their tag.
- GitHub docs ([reuse workflows](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows), [reference](https://docs.github.com/en/actions/reference/workflows-and-actions/reusing-workflow-configurations)): up to ten levels of workflows nest; a workflow that `./` calls comes from the commit of the caller; permissions can only stay or become smaller along the chain; only a directly called workflow gets a passed secret, and an environment secret that the caller does not pass is empty.
- `actions/runner`, `PermissionsHelper.cs` and `WorkflowTemplateConverter.cs` of `main`: the parser checks the permissions of the root and of each job of a called workflow against the calling job, with no read of `if` ([actions/runner#4151](https://github.com/actions/runner/issues/4151), open).
- Live check names in dan-petty/devops-cli: run 46542778241 of `release.yml` reports a skipped call as one skipped job with the name of the calling job, and run 46543609169 reports each job of a call that runs as `<calling job> / <job>`.
- Live runs of this repository with temporary workflows of a scratch branch. Runs 46550417396, 46550417525, 46550417501 and 46550416820: GitHub refuses a run, also one that would skip the call, when a job or the top level of the called workflow asks for more permissions than the calling job gives, when the called workflow does not declare an input of the call, and when the file is missing. Run 46550417514: a called workflow that sets the concurrency group of the caller gets "Canceling since a deadlock was detected". Run 46550417443: a skipped call reports the job `Publish`.
- Live run 46550417537: a called release workflow writes its outputs and then fails. A job with `!cancelled()` and the condition on `release_created` runs with those outputs, as `Publish / Assets` and `Publish / Image / Build`, with the job token and no passed secret. A job with only the condition on `release_created` is skipped. A re-run of one failed called job keeps the outputs of the failed release job, and "Re-run failed jobs" then runs the release job again, gets no release and skips each call.
- Live run 46552127727: the job `publish` of a render, with only the release job and the trigger replaced, checks out `inputs.sha`. After a failure, "Re-run failed jobs" runs only that job, with the same inputs.
- `release-please-action` at 45996ed, `src/index.ts`, `main`: the action writes the outputs of the releases before it writes the next release pull request. release-please 17.6.0, `src/manifest.ts`, `createReleasesForPullRequest`: it gives the releases only after the comment and the labels of the released pull request succeed.
- actionlint 1.7.12 in a git repository reports a missing `publish.yml`, an input that it does not declare, an unknown permission and an access that a permission does not have. It does not report permissions that are too small, and with no git repository it checks no local call. It refuses the form `$/` ([rhysd/actionlint#711](https://github.com/rhysd/actionlint/issues/711), open). zizmor 1.33.1 reports `self-repository` on the call of `./` without the ignore comment, and nothing with it.
- Copier 9.19.1, `Worker._ask`: it deletes a stored answer that the validator of the question refuses. A replay with a validator: an update to a template that refuses a stored value, and a recopy with a refused stored value, removed the job `publish` with exit code 0. With the check in the render, both commands fail.
- Copier 9.19.1, `_apply_update`: the patch of an update leaves out each file that matches `_skip_if_exists` of the new template.
- Replays of each repository of dan-petty that holds `.copier-answers.yml` with `_src_path` of this repository, on scratch copies: with no answer, `copier update --skip-answered --defaults` to a scratch tag of this change gives the same files as the update to v0.4.1, after the tag and the pinned commit are made equal. With the answer and a `publish.yml`, in each repository with the release flow, `release-please-config.json` stays, actionlint and zizmor accept both workflows, and the next update and a recopy keep the job `publish`. Only dan-petty/devops-cli, whose `release.yml` differs from the template, gets a conflict, once, in that file.
- Renders of v0.4.1 and of this change for nine answer sets without a publish call are the same byte for byte, after the tag and the pinned commit are made equal. An answer that goes back to `{}` gives the render without the call.
- The new and the changed cases fail with the template of `main` (19 of 229 cases), and 232 of 232 cases pass with this change.

## Existing Tool Considered
Copier answers and `_skip_if_exists`, the filter `mandatory` that the template already uses, GitHub reusable workflows and the outputs of release-please cover the need. The change builds no script, adds no tool and deletes no code.
