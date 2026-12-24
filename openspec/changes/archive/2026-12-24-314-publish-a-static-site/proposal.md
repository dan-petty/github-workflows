# Proposal: #314

## Why
The reusable workflow `.github/workflows/pages.yml` publishes only the documentation that `devops docs site build` makes. A repository that is itself a web page has its own `index.html` and its own files, so it cannot use the workflow and copies the upload and deploy steps with their action pins (#314). dan-petty/technoscaper is such a repository, and retric-ai/retric.ai holds such a copy.

## What Changes
- `.github/workflows/pages.yml` gets the optional input `site-path`, the folder of a finished static site, and the optional input `build-command`, the command that makes the folder. A call with one of them runs the new step `static`, which runs the command and fails when the folder has no `index.html`. It does not run the documentation build and its check.
- A call with neither input behaves as before. The jobs, their permissions and their action pins stay the same.
- `tests/test-pages.sh` runs the script of the step in a temporary folder.
- `README.md` describes `pages.yml` and its inputs.

The change fits one pull request.

## Capabilities
- `shared-workflow-pages`: the requirement of the documentation build applies to a call with neither input, and a new requirement holds the static site of a caller.

## Impact
A caller that pins an older release sees no change. A caller that wants its own static site pins the release that holds this change. No caller must change its file.

## Feasibility
- `action.yml` of actions/upload-pages-artifact v5.0.1 (commit 184611a949513b20f61dfa428290541c8711cfdf) takes any folder in `path`. It leaves out `.git`, `.github` and each name that starts with a dot.
- The devtools image 1.17.1 holds Node 24.24.0, so a command such as `node tools/site.mjs` runs with no install step.
- dan-petty/resume has a repository of the object format SHA-256, as dan-petty/technoscaper has, and `pages.yml` at v0.23.0 publishes it.

## Existing Tool Considered
The change calls the two official actions that the workflow already calls, actions/upload-pages-artifact and actions/deploy-pages. It adds no tool, and it deletes no code of this repository.
