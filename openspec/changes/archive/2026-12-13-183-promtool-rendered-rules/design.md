# Design

## Decisions

- **Read the folder `RENDERED`, not the sources.** The render step already writes each rendered object to its own file. A Helm chart and a Kustomize root both give their objects there, so one loop covers both.
- **Select by `kind` and by label, with `yq`.** The loop finds the files `ConfigMap-*.yaml` and `PrometheusRule-*.yaml` and then reads `.kind` and the label, so a file with another content is skipped.
- **Check only the `.yml` and `.yaml` keys.** Prometheus of the chart of dan-petty/infra loads only these keys of a rule ConfigMap, so other keys are no rules.
- **Give each value on standard input.** `promtool check rules` reads standard input when it gets no file, so no temporary file is needed. The step prints `Checking <file> (<key>)` first, so the output names the object.
- **Check each object before the step stops.** The step runs each check, then exits non-zero when one failed, so one run shows each finding.
- **Keep `promtool-rules`.** A plain rule file of a caller is no rendered object.

## Rejected alternatives

- **Make each caller list each rule file.** A list misses each new file, and the rules of a rendered object are in no file of the caller.
- **Add a rule linter to the devtools image.** `yq` and `promtool` already do the check, so a new tool adds a pin and a Renovate update for no gain.
