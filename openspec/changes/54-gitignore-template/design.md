# Design

## Decisions

- **A plain file `templates/repository/.gitignore`.** The two entries need no answer, so the file needs no Jinja.
- **Add `.gitignore` to `_skip_if_exists`.** Each repository adds its own entries, such as `.env` or a build folder. Copier writes the file only when the repository holds none, also on `copier update` and `copier recopy --overwrite`, so no update drops an entry.
- **Two entries only: `.data/` and `.venv/`.** `.data/` holds the files of agents and `.venv/` holds the Python environment, the two folders that the tools of every repository write. Other entries depend on the language of the repository.
- **Prove the third criterion offline.** The test renders the template, runs `git init`, writes a file under `.data/agent/` and expects that `git status --short` lists no path under `.data/`.

## Rejected alternatives

- **Render the `.gitignore` of `github/gitignore` for a language.** It is static, has no `.data/` entry and needs a question for the language.
- **Leave the template as the owner of the file.** Each `copier update` would replace the file and drop the entries of the repository.
- **A Copier question for extra entries.** The two entries need no answer. A question adds a prompt and a key of `.copier-answers.yml` with no gain.
