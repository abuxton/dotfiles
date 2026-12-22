# Design

- **Endpoints:** GitHub uses Atlassian Statuspage
  (`https://www.githubstatus.com/api/v2/summary.json`); GitLab uses status.io
  (`https://status.gitlab.com/1.0/status/5b36dc6502d06804c08349f7`). Both are
  public, unauthenticated JSON. Overridable with `GITHUB_STATUS_URL` /
  `GITLAB_STATUS_URL`, which the test uses with `file://` fixtures.
- **Parsing:** `jq` (already a Homebrew dependency). The GitHub
  "Visit www.githubstatus.com…" pseudo-component and component groups are
  skipped.
- **Exit codes:** 0 operational, 1 degraded, 2 check failed;
  `git_hosts_status` returns the worst of the two, so it works in scripts.
- **SSH timeouts:** macOS has no `timeout(1)`, so `_ssh_timeout` uses
  `perl -e 'alarm …; exec …'` (exit 142 on timeout). `ssh-add -l` exit codes
  give the agent state: 0 keys, 1 none, 2 unreachable, 142 hung.
- **SSH auth test:** `ssh -T -o BatchMode=yes git@<host>`; success is detected
  from output because GitHub exits 1 even on success.
- **Placement:** `.github_profile` is the existing git-hosting profile, already
  deployed and sourced; no new profile or loader changes needed.
