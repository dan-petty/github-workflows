# Proposal: #319

## Why
The reusable workflow `pages.yml` publishes the folder of its input `site-path`, but the repository template has no question for that folder. The caller that `pages_workflow` renders always builds the documentation site. A repository that publishes a static folder must edit its rendered `.github/workflows/pages.yml` by hand, and the template owns that file, so `copier update` conflicts with the edit and `copier recopy --overwrite` removes it (#319). dan-petty/danielpetty.com is such a repository.

## What Changes
- `copier.yml` gets the question `pages_site_path` (`str`, default empty), which Copier asks only when `pages_workflow` is `true`.
- With a value, the rendered `.github/workflows/pages.yml` passes `site-path` and starts on `<folder>/**` and on its own file. It holds no documentation path and no `project-review-url`, an input that does nothing for a static site.
- With the empty default, the rendered files are the same as before, and `.copier-answers.yml` holds no key of the answer.
- The render fails for a value that is not a plain relative folder.
- `tests/test-repository-template.sh` renders and checks both callers, and `README.md` and `templates/README.md` describe the two Pages questions.

The change fits one pull request.

## Capabilities
- `shared-workflow-pages`: two new requirements hold the static caller of the template and its refused values.

## Impact
A repository with no answer sees no change. A repository with a hand edit of its `pages.yml` gives the answer with `copier update --data pages_site_path=<folder>` and drops the edit.

## Feasibility
- `.github/workflows/pages.yml` declares the input `site-path` since v0.24.0, and its description says that `project-review-url` does nothing with it.
- `.github/workflows/pages.yml` of dan-petty/danielpetty.com holds the hand edit: `site-path: site` in place of `project-review-url`, and the path `site/**` in place of the documentation paths.
- Copier 9.19.1 renders both answers, and `actionlint`, `yamllint --strict` and the pin check of the template test pass for both.

## Existing Tool Considered
Copier, which the template already uses, covers the need with one question and one condition in a file that the template has. The change adds no tool, and it deletes no code of this repository.
