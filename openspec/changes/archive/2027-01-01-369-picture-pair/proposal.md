# Proposal: #369

## Why
`README.md` names the workflows in a table. A new reader has no overview of how a repository uses them (#369)

## What Changes
- `docs/assets/parts.mmd` is the text of the picture. `parts-light.png` and `parts-dark.png` are drawn from it, and `parts.sha256` holds its hash.
- `README.md` shows the picture of the theme of the reader after its first paragraphs, with a caption that states the same facts.
- A change of a picture also starts `.github/workflows/pages-caller.yml`, because the site holds the two files.

The change is documentation and alters no behavior that a consumer observes, so it has no spec delta. It fits one pull request.

## Capabilities
None: no spec changes.

## Impact
`README.md`, the paths of `.github/workflows/pages-caller.yml` and the new folder `docs/assets/`. The home page of the docs site and its link preview show the picture.

## Feasibility
- The section "Pin a release" of `README.md` names the callers that the template writes, the form of a pin and the role of Renovate.
- `devops docs site build --renderer vue --strict` of devops-cli 0.461.0 builds the site with the block. The reusable workflow `pages.yml` builds with devops-cli at `main`.

## Existing Tool Considered
`tools/pair.sh` of dan-petty/technoscaper (MIT) draws the pair, as "Make a picture" of `docs/DESIGN.md` in dan-petty/devops-cli tells. The change adds no tool and deletes no code.
