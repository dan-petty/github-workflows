# Design

## Decisions

- **A step checks the file before the action.** The action ends with success when the file is missing, so a renamed file would stop the issues with no failed run.
- **Each run creates a new issue.** The action can also update an issue. The workflow has no input for this, because no caller needs it.
- **No caller in this repository.** A caller on `push` would create an issue for each change of the workflow. `actionlint` and `zizmor` check the file, and the first run of devops-cli proves it.

## Rejected alternatives

- **Search for an open issue with the same title first.** It needs a script that this repository must keep. An open issue of the last period is work that is late, and a second issue shows this.
