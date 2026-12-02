# The make targets that the second call of ansible.yml in ci.yml runs. A caller uses the same form:
# each target is one check.
.PHONY: syntax lint

syntax:
	ansible-playbook --syntax-check collection/playbooks/greet.yml

lint:
	cd collection && ansible-lint
