# Tasks

## 1. Template and self-caller Pages workflow (workflows)

- [x] 1.1 Add `pages_workflow` to `copier.yml`, `templates/repository/.github/workflows/pages.yml.jinja`, `.github/workflows/pages-caller.yml`, and test assertions in `tests/test-repository-template.sh`.
  Verification: `$ tests/test-repository-template.sh && actionlint && zizmor --offline .github/ && git ls-files -z '*.yaml' '*.yml' | xargs -0 -r yamllint --strict`
