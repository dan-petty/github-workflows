# Design

## Decisions

- The input is `check-image` of `k8s-validate.yml`, next to `check-targets`, and only the job
  `Repository checks` reads it. The job `Validate` needs the tools of the devtools image.
- The image of the caller comes before `container`. A call with `container: false` and an image then fails on a
  runner with no Docker. The other order would ignore the image and run the checks with other tools.
- The container runs with `--user root`. The devtools image runs as root already, and the job gets only
  `contents: read`.
- The rule `unpinned-images` of zizmor reports each expression that it cannot read. The line has an inline ignore,
  which the owner approved on 2026-12-23 for that rule on that line only (#311).
  In its place, the expression selects the image of the caller only when the value holds `@sha256:`, and the first
  step fails the job for a value that does not end with a digest. `tests/test-container-input.sh` enforces the
  digest of the devtools image on the same line.
- The pin of the fixture image in `ci.yml` has no Renovate manager. The fixture tests the input and not the image,
  and an update for each devops-cli release would give a release of this repository. devops-cli keeps each `v*` tag.

## Rejected alternatives

- A step that refuses an image with no digest, with no test in the expression: the step runs in the container, so
  the image is pulled and started before the refusal. Rejected.
- A new reusable workflow for make targets in an image: it repeats the checkouts, the move of the script and the
  run step of the job `Repository checks`. Rejected, because the two copies drift.
- The `devops` command in the devtools image: the checks need the one release that the caller pins, and the
  devtools image has its own releases. Rejected.
- A `docker run` in the caller: the caller job then needs `actions/checkout`. Rejected, because external actions
  stay in this library.
- An input for the options of the container: no caller needs it, and it gives each caller the options of Docker.
  Rejected.
