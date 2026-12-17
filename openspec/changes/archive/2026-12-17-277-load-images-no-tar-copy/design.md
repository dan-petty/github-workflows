# Design

## Decisions

- The script reads the image store with `docker info --format '{{json .DriverStatus}}'`, the check of the Docker documentation. A test with a fake docker covers both values and an engine that does not answer.
- The workflow step redirects the output of the script to `$GITHUB_OUTPUT`. A pipe would hide the exit code of the script, because the default shell of a `run` step has no `pipefail`.
- The step `Set up Docker Buildx` stays for both drivers. With `driver: docker` the action creates no builder, so its post step removes none. The smoke stage keeps `--builder default`, which is the same builder on a runner with the default Docker context.
- The build step gets `builder` from the `name` output of the setup step. With `driver: docker` the action runs no `buildx use`, so a build with no `builder` would keep a `docker-container` builder that the runner selected, and copy the tar files. The output is the builder of the Docker context for `docker`, and the new builder for `docker-container`.

## Rejected alternatives

- Delete the step `Set up Docker Buildx`, or give it `driver: docker` for each runner. A caller sets `runs-on`, and a self-hosted engine that was upgraded from before version 29 keeps the graph driver store. Its `docker` driver cannot read the `registry` cache of the bake file.
- Skip the step with an `if`. The build would then use the builder that the runner selected before the job, which the workflow does not know.
- Push each image to a registry and pull it in place of `load`. The job would need write access to a registry, and a pull request writes nothing.
- Run `docker buildx use` before the build. It would change the builder of a self-hosted runner for its later jobs.
- Add an input for the driver. Each caller would have to know the image store of its runner.
