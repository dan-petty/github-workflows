# The repository checks of the fixture of the job "Repository checks" of k8s-validate.yml. The job
# calls them from this folder, and they need no secret and no network: install-fixture is the
# first line, check-setup is a make target, and scripts/check-script.sh is a script of the
# repository. A local run: `make install-fixture check-setup`.
.PHONY: install-fixture check-setup

# The first line leaves a file, which the later checks read, so they fail when the job runs them
# before it.
install-fixture:
	touch .fixture-installed

check-setup:
	@test -f .fixture-installed || { echo "the target install-fixture did not run before this check"; exit 1; }
