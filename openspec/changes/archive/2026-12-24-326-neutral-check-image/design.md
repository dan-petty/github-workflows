# Design

## Decisions

- The fixture needs an image whose user is not root, with `git` and `make`. The images of the languages on Docker Hub start as root, so they cannot show that the container runs with `--user root`.
- The target looks for the user of the image and not for a command. A command can arrive in the devtools image or on the runner later, and the test would then pass in the wrong place.
- The old target also found `devops` through the `PATH` of its image, `/app/.venv/bin`. The new target does not test that part. The workflow and `scripts/run-checks.sh` set no `PATH`.
- The tag has a date and a digest, so the image of the test does not move. Docker Hub still has a dated tag of this image from July 2025.

## Rejected alternatives

- `cimg/base`: its user has the id 1001, as the user of a GitHub-hosted runner, so the checkout could write also without root.
- The devtools image: it is the default, so the job would not show that the input works.
