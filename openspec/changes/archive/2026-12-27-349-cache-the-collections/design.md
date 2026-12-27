# Design

## Decisions

- **Key.** The digest of the requirements file and the value of `container`. A cache keeps its paths relative to the workspace, and the home folder of the container and the one of a runner with no container are at different places relative to it.
- **A step makes the digest, not `hashFiles`.** The step runs in `working-directory` and fails with the name of the file when it does not exist. `hashFiles` gives an empty text for a missing file.
- **Exact hit only, no `restore-keys`.** An older cache would hold the versions of an older file.
- **Save before the checks.** A check that fails says nothing about the install, and the next attempt then needs no Galaxy.
- **A cache service that does not answer fails no step** (`continue-on-error`). The job then installs the collections as before.

## Rejected alternatives

- **The ISO week in the key, as `k8s-validate.yml` has.** The schemas come from a branch and change with no pin. The collections have exact versions.
- **The git repositories as the source in each caller.** It works, but each caller changes its file, and the tag `11.0.0` of `devsec.hardening` names the version 10.6.0 in its `galaxy.yml`.
