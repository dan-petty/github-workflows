# Design: #314

## Decisions
1. **Two inputs of the same workflow.** `pages.yml` keeps one job Build and one job Deploy, so the permissions, the environment and the action pins of a Pages deploy stay in one place. The new step takes the place of the documentation build and its check.
2. **The command runs only in the job Build.** That job has the permission `contents: read`. The permissions `pages: write` and `id-token: write` belong to the job Deploy, which runs no code of the caller.
3. **The inputs reach the script through `env`.** The script holds no expression, as the other steps of the workflow do it.
4. **The step checks only `index.html`.** A static site can have any layout, and GitHub Pages needs only this file at its root.
5. **A command with no folder fails.** The workflow cannot know which folder the command made, and the upload of a wrong folder would publish wrong files.

## Rejected alternatives
- **A second reusable workflow for static sites.** Rejected: it would repeat the checkout, the upload and the whole job Deploy of `pages.yml`, and Renovate would update the same pins in two files.
- **The upload and deploy steps in the caller.** Rejected: each caller would hold its own action pins, as `.github/workflows/pages.yml` of retric-ai/retric.ai does now.
- **An artifact that a job of the caller uploads.** Rejected: the caller would still need a pinned action for the upload.
- **The form of `check-targets` of `k8s-validate.yml`, a make target or a script with its minutes.** Rejected: that input runs a list of checks and needs `scripts/run-checks.sh` from a second checkout. A site has one command, and the step has one time limit.
