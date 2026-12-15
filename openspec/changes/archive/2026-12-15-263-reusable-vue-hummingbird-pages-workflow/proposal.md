# Proposal: Add reusable Vue, Hummingbird, and OpenUI GitHub Pages workflow

## Why
Every repository of dan-petty needs a consistent, self-hosted GitHub Pages site built with the Vue 3, Hummingbird, and OpenUI design standard without duplicating workflow boilerplate or requiring per-repository `zensical.toml` files (#263).

## What Changes
- Add the reusable workflow `.github/workflows/pages.yml` that builds static sites via `devops docs site build --renderer vue`, verifies the generated site output (`index.html`, `.nojekyll`, `search-index.json`, `assets/ui/devops-ui.{css,iife.js}`, zero `.md` files), and optionally uploads and deploys the artifact to GitHub Pages when `deploy: true`.
- Add offline verification test `tests/test-pages.sh` and run it in `.github/workflows/ci.yml`.
- Document `pages.yml` in `README.md`.

This change fits one pull request.

## Feasibility
Confirmed against `dan-petty/devops-cli` (`devops docs site build --renderer vue --strict --output .data/site-src/site`, added in `dan-petty/devops-cli#10096`) and the existing reusable workflow conventions of this repository (`lint.yml`, `python-dist.yml`, `pre-commit.yml`, `actionlint`, `zizmor`, `yamllint`).

## Existing Tool Considered
Uses GitHub's official `actions/upload-pages-artifact` and `actions/deploy-pages` actions together with the shared `devops docs site build --renderer vue` command from `dan-petty/devops-cli` inside `ghcr.io/dan-petty/devtools`. No internal code is deleted.
