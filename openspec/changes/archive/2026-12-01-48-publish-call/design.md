# Design

## Decisions
- **The release caller of the template calls `.github/workflows/publish.yml` of the repository in the run that creates the release.** The template stays the one owner of `release.yml`, and the repository keeps the trigger, the order, the rerun and the credentials of a publication in one run.
- **The answer holds the permissions of the calling job.** The template knows no job of `publish.yml`, and a called workflow cannot raise the permissions of its caller. So only the repository can name them. An empty mapping renders no job, so one answer both turns the call on and bounds it.
- **The check reads the form only:** a mapping, names of lowercase words joined by `-`, and the access `read`, `write` or `none`. So an answer cannot add other YAML to the workflow. actionlint reports an unknown name and an access that a permission does not have, so the template keeps no list of permissions.
- **The check is part of the render, not a validator of `copier.yml`.** Copier discards a stored answer that a validator refuses and takes the default `{}`, so an update or a recopy then removes the job `publish` with exit code 0. A render that fails stops each command.
- **The job `publish` runs also when the job `release` fails after it creates the release** (`!cancelled()`). release-please creates the release before it writes the next release pull request. A failure there left the release with no publication, because a re-run of the release job finds no new release.
- **The answers file leaves out the default `{}`.** With the usual form of the file, each repository with the release flow gets a new line at its next update. The template removes the empty answer from the answers that it writes.
- **The call has the comment `# zizmor: ignore[self-repository]`.** zizmor asks for `$/`, which actionlint 1.7.12 refuses, and `lint.yml` runs both. The repository cannot add the comment to a file of the template, and the template renders no zizmor config. The comment ignores one rule on one line.
- **The call passes no secret.** The release job gets its secret by name, and a publication uses the job token or OIDC.
- **The repository owns `release-please-config.json` after the first copy.** Its keys state how the repository releases, such as `draft` for a release that gets files before its publication.

## Rejected alternatives
- **A publish workflow that a tag starts.** Each credential that can push a tag can then start a publication, and a repository needs a tag ruleset first (dan-petty/devops-cli#7980, design A).
- **The repository owns `release.yml`.** A new input, permission or pin of the caller then does not arrive with `copier update`, against the one owner of each file (`templates/README.md`, Owners; dan-petty/devops-cli#7980, design C).
- **A workflow on `workflow_run`.** It gets no output of the release job, so a script must find the release.
- **The condition with no status function.** GitHub then skips `publish` when the job `release` fails, also when the release exists (live run 46550417537 of this repository, job `Default if`).
- **Two jobs in the reusable release workflow,** one for the release and one for the release pull request. The call of the caller still fails as a whole, so the caller needs `!cancelled()` also then, and the check names of each caller change.
- **A validator of `copier.yml`.** Copier 9.19.1, `Worker._ask`: it deletes a stored answer that fails the validator, and `--defaults` then gives `{}`. A replay removed the job `publish` with exit code 0, on `copier recopy` and on an update to a template whose validator refused a stored value.
- **A fixed set of permissions in the template.** Each repository then gets the largest set, also one that only attaches files to its release.
- **`secrets: inherit` or a list of secrets as an answer.** zizmor refuses `secrets: inherit`, and the publication of dan-petty/devops-cli, the first repository with this need, uses no secret but the job token.
- **An ignore entry in the `.github/zizmor.yml` of each repository.** Each repository then adds it by hand before its lint passes.
