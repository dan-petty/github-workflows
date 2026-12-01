# The repository checks of the fixture of the job "Repository checks" of k8s-validate.yml. The job
# calls them from this folder, and they need no secret and no network: install-fixture is the
# first line, check-tool and check-setup are make targets, and scripts/check-script.sh is a
# script of the repository. A local run: `make install-fixture check-tool check-setup`.
.PHONY: install-fixture check-tool check-setup

# The first line leaves a file, which the later checks read, so they fail when the job runs them
# before it.
install-fixture:
	touch .fixture-installed

# The tool gojq comes from mise.toml of this folder: the job installed it with `mise install
# --locked`, so its path is in the mise data folder, not in the runner image.
check-tool:
	@command -v gojq >/dev/null || { echo "gojq is not on PATH"; exit 1; }
	@case "$$(command -v gojq)" in */installs/gojq/*) ;; *) echo "gojq is not the mise install: $$(command -v gojq)"; exit 1;; esac
	@test "$$(echo '{"a":1}' | gojq .a)" = 1

check-setup:
	@test -f .fixture-installed || { echo "the target install-fixture did not run before this check"; exit 1; }
