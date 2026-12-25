# Design

## Decisions

- The rule stands in `k8s.json`, because only a repository with manifests under `k8s/` runs this image.
- An approval and not `enabled: false`: the dashboard then still shows that a new major exists.
- #211 removed this hold on purpose, in one rule with the majors of Node and of the chat server, so that each update merges itself. This change brings back only the part of the database. An update of Renovate changes only the image, and CloudNativePG asks for a new archive name in the same change.
- The holds for Node, for Python and for the chat server stay away, because those updates need no migration of an archive.
- An approval opens a pull request that changes only the image and merges itself. Thus the text of the rule asks for a pull request of its own, with the image and the new `serverName` in each file that names the archive. A restore test names it too: with the old name it would restore the old backup with the new image and fail.

## Rejected alternatives

- A copy of the rule in each repository: a repository without the copy merges the major by itself.
