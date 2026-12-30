# Design

## Decisions

- **The number of the attempt is the limit.** A run with `run_attempt` above 1 gets no new attempt. No label, comment or cache holds a state that can be lost.
- **Each failed job needs evidence.** One job with no temporary cause means that the pull request needs a new commit, which runs each check again.
- **A failed test wins over a network text.** Some suites print network errors on purpose. Without this rule, 5 real failures of the 453 runs would get a new attempt.
- **Only the 80 lines before an error count.** A step that passed can print a warning about the network.
- **The comment holds no text of a log.** The code of the pull request writes the log.

## Rejected alternatives

- **A row in the roadmap Service of devops-cli.** Its token has `actions: read`. A new permission of the App would let the Service start and stop each workflow, for all repositories. The token of a workflow run is valid for one repository and one job.
- **An empty commit.** It runs each check again, and the reviews of the old commit do not count for the new one.
- **A model that reads the log.** The causes are few and have fixed texts.
