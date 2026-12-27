# Design

## Decisions

- **Key.** The digest of the requirements file, and a digest of `$HOME` and `$GITHUB_WORKSPACE`. A cache keeps its paths relative to the workspace. The home folder is at another place relative to it in a container, on a runner with no container, and on a runner with another work folder. With the wrong place the restore is a hit, the install is skipped, and each check fails until the file changes.
- **The install uses `--force-with-deps`.** `actions/cache` reports a broken extraction as no hit and leaves what it wrote. `ansible-galaxy` then reports "Nothing to do" for a collection with missing files, and the job would save that folder. `--force` alone installs only the collections that the file names, and not a broken dependency of one of them.
- **A step makes the digest, not `hashFiles`.** The step runs in `working-directory` and fails with the name of the file when it does not exist. `hashFiles` gives an empty text for a missing file.
- **Exact hit only, no `restore-keys`.** An older cache would hold the versions of an older file.
- **Save before the checks.** A check that fails says nothing about the install, and the next attempt then needs no Galaxy.
- **A cache service that does not answer fails no step** (`continue-on-error`). The job then installs the collections as before.

## Rejected alternatives

- **The ISO week in the key, as `k8s-validate.yml` has.** The schemas come from a branch and change with no pin. The collections have exact versions.
- **The git repositories as the source in each caller.** It works, but each caller changes its file, and the tag `11.0.0` of `devsec.hardening` names the version 10.6.0 in its `galaxy.yml`.
