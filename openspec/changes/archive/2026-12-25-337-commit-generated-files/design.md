# Design: #337

## Decisions
1. **Two jobs, and an artifact between them.** The build runs the code of updated packages. The job Build has no secret, and its checkout keeps no token. The job Commit reads the key of the App, and it takes the artifact as files only.
2. **Both jobs check out the head of the pull request.** The default of `actions/checkout` is the merge of the head with `main`. The job Commit adds the files to the head, so the files must be the build of that commit.
3. **The job Build checks the path.** The job Commit deletes the entries of the folder, and it starts only after Build succeeds on the same commit. `realpath -m` gives the same path only for a relative path with no part `.` or `..`, with no slash at its end and with no symbolic link. The upload reads the path as a pattern, so the characters of a pattern are not permitted.
4. **The commit has the author that Renovate knows.** Renovate takes a branch as changed by a person when the email of a commit is not its own, and then it does not rebase the branch. The ID in the email is that of the bot user of the App, which `gh api /users/<slug>[bot]` gives.
5. **The token is in one `git -c http.extraheader` call.** `actions/checkout` uses the same header. No remote URL and no file of `.git` holds the token, and the runner masks the encoded value.
6. **The push is no force push.** A branch that moved during the run keeps its commit, and the run of the new head adds the files.
7. **`core.fileMode=false` for the stage.** An artifact keeps no mode of a file. Git then keeps the mode of each file that it holds.
8. **Hidden files are in the artifact.** The job Commit deletes each entry of the folder first, so a hidden file that the artifact leaves out would leave the repository.
9. **No repository in the artifact.** `git add` records a nested repository as a submodule. In the next run, `git` reads the config of that repository, and `core.fsmonitor` of it can name a program. So the step `stage` refuses an entry `.git` before `git` reads the folder, and it runs before the token exists.
10. **A build that is not reproducible fails.** The head is then the commit of this workflow, with its author and its message as `git stripspace` cleans it, and the same sources gave other files. A commit in each run would have no end. The check covers one call: two calls with different messages, on one folder or on two, can still start each other when both builds are not reproducible. So the README permits only a build that gives the same files each time.
11. **Each job needs a new runner.** The package code can leave a program on a runner that stays, and the job Commit would then start it with the token. The workflow cannot check this, so the document states it.
12. **`--force` for the stage.** Without it, git leaves out a new file that `.gitignore` matches, and the check that compares the folder fails with no reason.

## Rejected alternatives
- **`postUpgradeTasks` of Renovate.** Rejected: the build then runs in the process that holds the token of the App (the plan of dan-petty/homelab#2256).
- **One job that builds, commits and pushes.** Rejected: the code of a package can then read the token.
- **`GITHUB_TOKEN` for the push.** Rejected: a push with it starts no workflow, so the required checks do not run on the new commit ([GitHub docs](https://docs.github.com/en/actions/security-guides/automatic-token-authentication#using-the-github_token-in-a-workflow)).
- **`gh auth git-credential` as the credential helper.** Rejected: the test cannot run the real helper without a network, and the header has a local proof.
- **The two jobs in the repository of the caller.** Rejected: the owner rule puts a workflow that uses an external action in this repository, and each caller would hold its own action pins.
