# Design

## Decisions

- **Mark the change as breaking.** `copier update` takes the change with the stored answers, but a devops-cli before 0.430.0 stops at a render with no settings file. Before `v1.0.0`, the release then gets the next minor version.
- **Delete the root `github/repository.yaml` too.** It has no reader, and the OpenTofu root `tf/github/dan-petty` holds the settings of this repository.
- **Check the exact keys of `.copier-answers.yml`.** The file list alone does not show a question that feeds no file.
- **Keep the case of the title check name.** The ruleset `main` requires `PR title / Semantic PR title`, and a new job name would block each pull request. The case compares the two job names with that text.
- **Keep the refusal at `copier update`, with the answer `scopes`.** It is the only case of a refused stored answer at an update.
- **Remove the requirement "Hand-written schema removed".** No file uses the schema since #213, and the text would keep the name of a deleted file.

## Rejected alternatives

- **The type `fix` with no `!`.** The release would then show no sign that an older devops-cli cannot use it.
- **Keep the root file with a new comment.** It stays a copy with no reader.
- **A permanent case that updates from a tag with the file.** It tests Copier, not the template, and it keeps the name of the deleted file. The updates of the real repositories prove the deletion one time.
- **Keep the questions with no file that uses them.** A person would answer them, and nothing would change.
