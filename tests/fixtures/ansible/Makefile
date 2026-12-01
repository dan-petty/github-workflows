# The make targets that the second call of ansible.yml in ci.yml runs. A caller uses the same form:
# one target installs the tools, and each other target is one check.
.PHONY: install syntax lint

install:
	uv sync --locked

syntax:
	ansible-playbook --syntax-check collection/playbooks/greet.yml

lint:
	cd collection && ansible-lint
