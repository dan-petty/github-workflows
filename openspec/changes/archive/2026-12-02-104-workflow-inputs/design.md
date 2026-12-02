# Design

## Decisions
- **One step installs the collections.** Collections are project dependencies, and the image holds none. The step writes into the default collections path of the job user, which each later step of the job reads, so no `ANSIBLE_COLLECTIONS_PATH` is needed. The value reaches the shell through `env`, quoted.
- **The path is relative to `working-directory`,** as every other input path of the workflow is.
- **A second validator step, not a change of the first.** With `config_file_path` the action validates only the listed files. A second step keeps the default locations and the `hashFiles` skip of the first step unchanged.
- **The proof is a real case.** The syntax check of a playbook that needs `ansible.posix` fails without the install and passes with it. The extra config file of the fixture is valid, so the job `Workflows / Lint` fails when the action cannot read the path.

## Rejected alternatives
- **The official ansible-lint action.** It needs `wget` and installs its own ansible-lint, so it cannot run in the devtools container.
- **A make target of the caller that installs the collections.** The ansible-lint step runs when `check-targets` is empty, and every caller would repeat the same command.
- **One step with a default list of files plus the input.** The action takes either the list or the default locations, so the step would need a copy of the default list.
