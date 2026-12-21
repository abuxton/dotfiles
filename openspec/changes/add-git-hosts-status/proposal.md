# Proposal

## Why

When a push, PR or CI run misbehaves, the first question is "is GitHub or
GitLab down?". Answering it means opening two status websites. A shell command
answers it faster. The same applies locally: after the OpenSSH 10.6 upgrade the
macOS launchd `ssh-agent` stopped answering (exit 255, thousands of respawns),
so every `ssh`/`git` call that used the agent hung with no error.

## What Changes

- Add `github_status`, `gitlab_status` and `git_hosts_status` (with aliases
  `github-status`, `gitlab-status`, `git-hosts-status`) to `.github_profile`.
  They query the public status APIs (no auth), print the overall state plus any
  degraded components, active incidents and in-progress maintenance. `-a` lists
  every component.
- Add local SSH helpers to `.github_profile`: `ssh_status` (agent responsive,
  launchd job state, keys, permissions, known_hosts, auth to each host),
  `ssh_debug <host>` (effective config + filtered `ssh -vvv` trace that names a
  hung agent), `ssh_agent_restart` and `ssh_trust_host <host>`; hyphenated
  aliases for each. Every agent/network call is time-limited.
- Add `tests/test-git-hosts-status.sh` (fixtures and fake agents, bash and zsh).
- CHANGELOG entry.

## Capabilities

### New Capabilities
- `git-hosts-status`: check GitHub and GitLab service status from the shell.
- `ssh-diagnostics`: check and debug the local SSH client and agent.

### Modified Capabilities

## Impact

`.github_profile` only; it is already symlinked by `setup.sh` and sourced by
`.zshrc` and `.bash_profile`. No network access at shell start-up.
