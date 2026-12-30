# Tasks

## 1. Add the workflow

Kind: workflows.

- [x] 1.1 `.github/workflows/issue-from-file.yml` is the reusable workflow of the spec
  - Verification: `$ actionlint .github/workflows/issue-from-file.yml && zizmor --offline .github/`

## 2. Add it to the documents

Kind: documents.

- [x] 2.1 `README.md` lists the workflow and has the section `### issue-from-file.yml`
  - Verification: `$ grep -n '^### .*issue-from-file\.yml' README.md`

## 3. Pending after the merge

- Pending an agent: after the release, a manual run of the caller of dan-petty/devops-cli#12131 creates one issue with its title, text and labels.
