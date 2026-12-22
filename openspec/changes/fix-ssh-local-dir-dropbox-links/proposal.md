# Proposal

## Why

`setup.sh` deploys `~/.ssh` as a symlink to `~/Dropbox/profile/dotfiles/ssh`.
Since the OpenSSH 10.6 upgrade, the macOS launchd `ssh-agent` creates its
sockets in `~/.ssh/agent` at startup. macOS privacy protection (TCC) blocks the
launchd agent from opening a `~/.ssh` that resolves into
`~/Library/CloudStorage`, so the agent exits 255 in a respawn loop. Every `ssh`
or `git` call that uses the agent then hangs with no error. This is the root
cause of the symptom that `ssh_status` (add-git-hosts-status) reports.

The agent's own stderr, captured through a debug copy of the launchd job:

```
agent_cleanup_stale: opendir "/Users/abuxton/.ssh/agent": Operation not permitted
mkdir_path: open("/Users/abuxton/.ssh"): Operation not permitted
main: Couldn't prepare agent socket
```

## What Changes

- Keep Dropbox as the single, synced copy of the SSH files.
- `setup.sh` makes `~/.ssh` a real local directory (mode 700) and symlinks each
  entry of the source into it, skipping `agent/`, `.DS_Store` and self-links. A
  directory symlink left by the old deployment is replaced. The Dropbox folder
  is never modified.
- Fix the unquoted `readlink $target` in `create_symlink`, which broke on names
  with spaces.
- `SETUP_SH_NO_MAIN=1` loads setup.sh's functions without running setup, for
  tests. A plain `source setup.sh` still runs setup.
- Add `tests/test-setup-ssh-links.sh`.

## Non-goals

- Moving SSH files out of Dropbox or changing what is synced.
- Changing `ssh_status`/`ssh_agent_restart`.
