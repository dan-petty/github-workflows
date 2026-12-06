# Tasks

## 1. Hold the header of the labels template in the template test

Kind: test. Reads: `tests/test-repository-template.sh`, `templates/repository/.github/labels.yml.jinja`, `openspec/changes/143-correct-the-labels-yml-comment-about/specs/pr-title-scopes/spec.md`. Changes: `tests/test-repository-template.sh`.

- [x] 1.1 Add the helper `header` to `tests/test-repository-template.sh` after the helper `labels`, and the 4 cases after the case `defaults: labels`, with these comments:

  ```bash
  # header FILE: the header comment of the template file templates/repository/FILE, on one line, with
  # the marker "# " removed. The title check reads no labels file: the answer scopes gives the scope/*
  # labels and the scopes of the title caller.
  header() {
    sed -n '/^[^#]/q; s/^# \{0,1\}//; p' "$root/templates/repository/$1" | tr '\n' ' '
  }
  ```

  ```bash
  # The header of the labels template names the answer scopes, the labels scope/* and the title check
  # that reads no labels file (#143).
  for text in "answer \`scopes\`" 'scope/*' 'no labels file'; do
    expect "labels template header: $text" "1" \
      "$(header .github/labels.yml.jinja | grep -c -F -- "$text" || true)"
  done
  expect "labels template header: no sentence that the check accepts the scope of a label of the file" "" \
    "$(header .github/labels.yml.jinja | grep -o -F 'PR title check accepts the scope of' || true)"
  ```

  Add the bullet of the case to the list at the head of the file, after the bullet that ends `and no file with the suffix .jinja,`:

  ```bash
  #   - the header comment of the labels template: the answer scopes, the labels scope/* and that the
  #     title check reads no labels file,
  ```
  - Verification: `$ bash tests/test-repository-template.sh` fails the 3 cases whose name starts `labels template header:` and whose expected text is `1`, and passes the case `labels template header: no sentence that the check accepts the scope of a label of the file`, before 2.1
  - Verification: `$ git grep -c 'the header comment of the labels template' -- tests/test-repository-template.sh` prints `1`

## 2. State where the scopes of the title check come from in the labels template

Kind: documents. Reads: `templates/repository/.github/labels.yml.jinja`, `templates/repository/.github/workflows/pr-title.yml.jinja`, `.github/workflows/pr-title.yml`, `.github/labels.yml`, `templates/README.md`, `openspec/changes/143-correct-the-labels-yml-comment-about/specs/pr-title-scopes/spec.md`. Changes: `templates/repository/.github/labels.yml.jinja`, `templates/README.md`.

- [x] 2.1 Replace lines 1-10 of `templates/repository/.github/labels.yml.jinja`, the header comment, with these 10 lines. Keep the Jinja comment of line 11 and each other line of the file unchanged, and keep each line under 120 characters, the limit of `.yamllint.yaml` for the render:

  ```text
  # The labels of this repository only. `devops repos onboard` adds each label that is missing on
  # GitHub. The workflow labels, such as type/* and status/*, come from devops-cli. Intake gives an
  # issue the scope/* label of its Conventional Commit scope. The Copier answer `scopes` gives both
  # these scope/* labels and the list of scopes of the PR title check, which the template writes into
  # .github/workflows/pr-title.yml; the check reads no labels file. It also accepts ci, deps, docs,
  # main and spec in every repository, with or without a label. Each scope/* label is gray (DCDCD6),
  # as in devops-cli. The template writes this file from the answers scopes, scope_descriptions and
  # extra_labels: change a scope, its description or a label of this repository that is not a scope
  # with `copier update --data scopes=<scopes>`, `--data scope_descriptions=<mapping>` or
  # `--data extra_labels=<mapping>`, not here.
  ```
  - Verification: `$ bash tests/test-repository-template.sh` exits 0 and prints no line that starts `FAIL`
  - Verification: `$ ! git grep -n -F 'The PR title check accepts the scope of' -- templates/`
- [x] 2.2 Add the bullet of the case to the list of the section `Test` of `templates/README.md`, after the bullet that ends `and no file with the suffix .jinja,`, as this line:

  ```text
  - the header comment of the labels template: the answer `scopes`, the labels `scope/*` and that the PR title check reads no labels file,
  ```
  - Verification: `$ git grep -n 'the header comment of the labels template' -- templates/README.md` prints 1 line, the new bullet of the section `Test`
- [x] 2.3 Confirm that the copy `.github/labels.yml` already states the same rule, that the PR title check accepts the scopes that `.github/workflows/pr-title-caller.yml` lists, and change nothing in it
  - Verification: `$ git grep -n -F 'The PR title check accepts the scopes' -- .github/labels.yml` prints 1 line, line 3 of the file
  - Verification: `$ git status --porcelain -- .github/labels.yml` prints nothing

## Criteria

- Group 1: The script holds the helper `header` and the 4 cases, and the 3 positive cases fail on the header of the base commit, which holds neither the answer nor the text `no labels file`.
- Group 2: The header names the Copier answer `scopes` as the source of the `scope/*` labels and of the scopes of the title check, states that the check reads no labels file, and holds no sentence that the check accepts the scope of a label of the file. Each case of `tests/test-repository-template.sh` passes, the labels of the render stay the same, and `.github/labels.yml` keeps its content.
- The 2 scenarios of the delta `openspec/changes/143-correct-the-labels-yml-comment-about/specs/pr-title-scopes/spec.md` hold: the cases `labels template header: ...` pass, and each render holds the labels `scope/*`, their descriptions and the labels of `extra_labels`.

## Workflow follow-up

- Pending an agent: after the merge, run `bash tests/test-repository-template.sh` on `main` and post one comment with the 4 lines that start `ok   labels template header:` and the number of lines that start `FAIL`, which must be 0.
- Pending an agent: after the merge, run `git grep -n -F 'no labels file' -- templates/repository/.github/labels.yml.jinja` and `git grep -n -F 'pr-title-caller.yml' -- .github/labels.yml`, and post the 2 sentences in one comment, stating whether each file names the same rule: the answer `scopes` of the template, and the list `pr-title-caller.yml` of this repository, give the scopes of the title check, which reads no labels file (templates/README.md, "Owners", asks a second agent for this comparison in one comment).
- Pending a person: the merge of this pull request, because the merge of a pull request outside homelab stays with a person.
