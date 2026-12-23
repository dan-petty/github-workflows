# The repository checks of the fixture of the job "Repository checks" of k8s-validate.yml. The job
# calls them from this folder, and they need no secret and no network: install-fixture is the
# first line, check-setup is a make target, and scripts/check-script.sh is a script of the
# repository. A local run: `make install-fixture check-setup`.
.PHONY: install-fixture check-setup check-image check-host

# The first line leaves a file, which the later checks read, so they fail when the job runs them
# before it.
install-fixture:
	touch .fixture-installed

check-setup:
	@test -f .fixture-installed || { echo "the target install-fixture did not run before this check"; exit 1; }

# ci.yml calls this target with the input check-image. The image of the caller holds the command
# devops, and the devtools image and the runner hold none.
check-image:
	devops --version
	test "$$(id -u)" = 0

# ci.yml calls this target with container: false. The user of the GitHub-hosted runner is not root.
check-host:
	test "$$(id -u)" != 0
