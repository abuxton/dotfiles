## ADDED Requirements

### Requirement: Report local SSH health
`.github_profile` SHALL define `ssh_status [-n] [host...]` (default hosts
github.com and gitlab.com), usable in bash and zsh, returning 1 on any problem.

#### Scenario: Hung agent
- **WHEN** `SSH_AUTH_SOCK` accepts connections but the agent never replies
- **THEN** `ssh_status` reports the agent as not responding within seconds and does not hang

#### Scenario: Missing agent socket
- **WHEN** `SSH_AUTH_SOCK` points at no socket
- **THEN** the missing socket is reported

#### Scenario: Missing host key
- **WHEN** a host has no `known_hosts` entry
- **THEN** it is reported with the `ssh_trust_host` command to fix it

#### Scenario: Offline
- **WHEN** `-n` is passed
- **THEN** no network connection is made

### Requirement: Debug a connection
`ssh_debug <host>` SHALL print the effective config and a filtered verbose
trace, keep the full log under `$TMPDIR`, and say when the connection stalled
waiting for the agent.

### Requirement: Repair helpers
`ssh_agent_restart` SHALL restart the macOS launchd agent (or start a
per-shell agent elsewhere) and confirm it responds. `ssh_trust_host` SHALL show
key fingerprints and add them to `known_hosts` only after confirmation.
