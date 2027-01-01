# Tasks

## 1. The picture

Kind: documents. Changes: `docs/assets/`, `README.md` and `.github/workflows/pages-caller.yml`.

- [x] 1.1 Write the text of the picture and draw the pair
  - Verification: `$ cd docs/assets && sha256sum --check parts.sha256`
- [x] 1.2 Put the picture, its alt text and its caption into `README.md`
  - Verification: `$ devops docs site build --renderer vue --strict`
- [x] 1.3 Start the Pages workflow for a change of a picture
  - Verification: `$ actionlint .github/workflows/pages-caller.yml`

## 2. Archive the change

- [x] 2.1 Archive the change in the last commit of the pull request
  - Verification: `$ ls openspec/changes/archive | grep -- -369-picture-pair`

## Workflow follow-up

- Pending an agent: after the merge, open the home page of the site in the light and the dark theme. The check passes when each theme shows its own picture.
- Pending a person: upload `docs/assets/parts-light.png` as the social preview of the repository, because no command can do it.
