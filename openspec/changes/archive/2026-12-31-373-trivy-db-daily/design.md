# Design

## Decisions

- **Trivy judges the age of a copy.** The database names the time at which it gets old. No script compares it before a scan, so no second rule can differ from the rule of Trivy.
- **The key holds the time.** The refresh reads the key of the newest copy and downloads nothing to decide.
- **Two runs a day.** A build is 0 to 6 hours old when a job downloads it, so a copy is valid for 18 to 24 hours. One run a day leaves up to 6 hours with an old copy. In that time each scan downloads the database.
- **A failed restore does not fail the job.** The scan then downloads the database, as before.
- **The Java database is an input.** It has about 1 GB, and only an image with a Java archive needs it.
- **Two copies stay.** A job that started before the refresh can still read the older copy.

## Rejected alternatives

- **A copy with `--skip-db-update`.** An old copy then passes with no message.
- **A mirror of the database in GHCR.** Each scan still downloads from a registry.
- **A copy for the scan that gates a release.** That job can write packages. It downloads its own database, so no cache reaches it.

## Risks

- A pull request can write a cache of its own ref, with a wrong database. The same pull request can also change the workflow or the ignore file, and no other ref reads its cache. The scan of the release reads no copy.
