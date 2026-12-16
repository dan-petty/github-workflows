# Design

## Decisions

- **The report scan and the gate scan are two runs.** The report scan keeps `--severity HIGH,CRITICAL`, so code scanning holds each HIGH finding for every value of `gate-severity`. The gate scan writes its table to `/dev/null`: the findings table of the job log comes from the report severities.
- **A report scan with a nonzero code is a scan that did not finish.** It passes `--exit-code 0`. The status file holds that code, so the job fails also for a report-only target, as before.
- **The default stays `HIGH,CRITICAL`.** A caller that passes no input gets the same gate.
- **The input takes `HIGH,CRITICAL` or `CRITICAL` only.** The SARIF file and the table hold these severities, so each finding that fails a job is in both. A wider value would fail a job on a finding that no log names.
- **A report-only target also prints the table.** A caller keeps each HIGH finding in the job log (dan-petty/devops-cli `SECURITY.md`). Only the log changes.

## Rejected alternatives

- **Add ignore entries to the caller.** `dan-petty/devops-cli` removed its entries with the HIGH gate (dan-petty/devops-cli#10309). Each new release of a tool adds entries.
- **Make each devops-cli target a report-only target.** Then a CRITICAL finding fails no job.
- **Change the default to `CRITICAL`.** It lowers the gate of each caller that did not ask for it.
- **Read the severities from the SARIF file with `jq`.** It is a second gate implementation beside `trivy --severity`.
