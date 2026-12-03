# Tasks

## 1. Delete the actionlint work-arounds

Kind: other. Changes: `.github/actionlint.yaml`, `README.md`.

- [x] 1.1 Delete `.github/actionlint.yaml`
  - Verification: `$ test ! -e .github/actionlint.yaml && actionlint`
- [x] 1.2 Link the row of actionlint in `README.md`, "lint.yml", to kjanat/actionlint
  - Verification: `$ git grep -n 'kjanat/actionlint' -- README.md`

## Workflow follow-up

- The switch of the local calls to the self-repository form `uses: $/...`, and the deletion of the rule `self-repository` of `.github/zizmor.yml`: #152.
