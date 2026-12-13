# template-gitignore Specification

## Purpose

The `.gitignore` that the repository template renders, so that a new repository ignores the folders that its tools write, and keeps the entries that the repository adds.

## Requirements

### Requirement: The template renders a .gitignore
The repository template SHALL render a `.gitignore` on the first copy.

#### Scenario: The default answers render the file
- **WHEN** `tests/test-repository-template.sh` renders the working tree with the default answers
- **THEN** the case `defaults: files` passes, and the render holds `.gitignore`

### Requirement: The .gitignore lists the folders of the tools
The rendered `.gitignore` MUST list `.data/` and `.venv/`, each on a line of its own, and `git status --short` in a render MUST list no path under `.data/`.

#### Scenario: The lines of the default render
- **WHEN** `tests/test-repository-template.sh` checks the `.gitignore` of the default render
- **THEN** the case `defaults: .gitignore` passes and finds the lines `.data/` and `.venv/`

#### Scenario: A file under .data/ stays untracked and hidden
- **WHEN** `tests/test-repository-template.sh` runs `git init` in the default render and writes a file under `.data/agent/`
- **THEN** the case `defaults: .data/ is ignored` passes, and `git status --short` lists no path under `.data/`

### Requirement: The repository keeps its own .gitignore
`copier update` and `copier recopy --overwrite` MUST keep each entry that a repository adds to its `.gitignore`.

#### Scenario: Update after the repository changes the file
- **WHEN** `tests/test-repository-template.sh` writes `.env` into the `.gitignore` of a render of `v1.0.0` and updates it to `v1.1.0`
- **THEN** the case `update: each file of the repository keeps its content` passes, and the updated `.gitignore` still holds `.env`
