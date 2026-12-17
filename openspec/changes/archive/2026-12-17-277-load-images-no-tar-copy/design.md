# Design

## Decisions

- The script reads the image store with `docker info --format '{{json .DriverStatus}}'`, the check of the Docker documentation. A test with a fake docker covers both values and an engine that does not answer.
- The workflow step redirects the output of the script to `$GITHUB_OUTPUT`. A pipe would hide the exit code of the script, because the default shell of a `run` step has no `pipefail`.
- The step `Set up Docker Buildx` stays for both drivers. With `driver: docker` the action creates no builder, so its post step removes none. The smoke stage keeps `--builder default`, the same builder.

## Rejected alternatives

- Delete the step `Set up Docker Buildx`, or give it `driver: docker` for each runner. A caller sets `runs-on`, and a self-hosted engine that was upgraded from before version 29 keeps the graph driver store. Its `docker` driver cannot read the `registry` cache of the bake file.
- Skip the step with an `if`. The build would then use the builder that the runner selected before the job, which the workflow does not know.
- Push each image to a registry and pull it in place of `load`. The job would need write access to a registry, and a pull request writes nothing.
- Add an input for the driver. Each caller would have to know the image store of its runner.
