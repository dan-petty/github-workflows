# Design: #319

## Decisions
1. **One question with an empty default.** `pages_site_path` names the folder, and the empty value keeps the documentation site, as the input `site-path` of `pages.yml` does.
2. **Copier asks it only with `pages_workflow`.** The question has `when: "{{ pages_workflow }}"`, as `release_type` depends on `release_flow`.
3. **The folder replaces the documentation paths.** A change of a document does not change a static site, so it starts no deploy. The path of the workflow file stays.
4. **The template file checks the answer, not a validator.** Copier 9.19.1 discards a stored answer that a validator refuses and takes the default. `copier update` would then publish the documentation site in place of the static site with no error.
5. **The answer is a plain folder.** The value goes into a path filter of GitHub, where `.`, a trailing slash and an empty segment match nothing and `*` is a pattern. So the render refuses them, with an absolute path, a `..` segment and whitespace.
6. **`to_nice_yaml` writes the input.** It leaves `site` with no quotes and puts quotes around a folder name such as `1.10`, which YAML else reads as a number.

## Rejected alternatives
- **The folder as an addition to the documentation paths.** Rejected: each change of a document would deploy an unchanged site.
- **A second template file for the static caller.** Rejected: both callers have the same pin, permissions and concurrency, so one file with a condition holds them once.
- **`pages.yml` in `_skip_if_exists`.** Rejected: the repository would then own the pin of the reusable workflow, and `copier update` would not move it to the new release.
- **A question for `build-command`.** Rejected: #319 asks only for a folder that the repository holds, and the input stays free for a later question.
