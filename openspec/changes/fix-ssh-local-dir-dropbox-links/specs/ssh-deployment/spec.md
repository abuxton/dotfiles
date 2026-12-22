# Spec Delta

## Purpose

Deploy SSH configuration from a synced source without breaking the macOS
launchd ssh-agent.

## ADDED Requirements

### Requirement: Local ~/.ssh directory
`setup.sh` SHALL deploy `~/.ssh` as a real directory with mode 700, never as a
symlink, when an SSH source (`$DOTFILES_DIR/.ssh` or
`~/Dropbox/profile/dotfiles/ssh`) exists.

#### Scenario: Old directory symlink
- **WHEN** `~/.ssh` is a symlink to the source and `setup.sh` runs
- **THEN** `~/.ssh` is a real directory with mode 700, and the source is unchanged

#### Scenario: Dry run
- **WHEN** `setup.sh --dry-run` runs and `~/.ssh` is a symlink
- **THEN** the symlink is left in place, and the output lists each entry that would be linked

### Requirement: Entries link into the source
Each entry of the source SHALL be symlinked into `~/.ssh` under the same name,
except `agent`, `.DS_Store` and `.ssh`.

#### Scenario: Normal deployment
- **WHEN** the source holds `config`, keys and `known_hosts`
- **THEN** each is a symlink in `~/.ssh` that resolves to the source file, and `~/.ssh/agent` is not a link

#### Scenario: Re-run
- **WHEN** `setup.sh` runs again with nothing changed
- **THEN** it reports the links as already correct and backs nothing up

#### Scenario: New source entry
- **WHEN** a file is added to the source and `setup.sh` re-runs
- **THEN** it is linked into `~/.ssh`

#### Scenario: Conflicting local file
- **WHEN** `~/.ssh/config` is a real file
- **THEN** it is backed up to `~/.dotfiles.backup` and replaced by a link

### Requirement: launchd agent works
With the deployment applied, the launchd `ssh-agent` SHALL start and answer
requests.

#### Scenario: After setup on macOS with OpenSSH 10.x
- **WHEN** a client connects to the launchd `SSH_AUTH_SOCK`
- **THEN** `ssh-add -l` answers within 5 seconds, and the job's state is `running`
