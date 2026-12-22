# Design

## Context

The launchd agent (`/usr/bin/ssh-agent -l`) is spawned on demand by launchd. It
has no GUI to request TCC consent, so it can't read `~/Library/CloudStorage`. A
terminal-launched `ssh` can, because the terminal app holds the grant. The agent
only needs `~/.ssh` and `~/.ssh/agent` to be local. It never reads key files:
`ssh`/`ssh-add` read them and pass the key material to the agent.

## Decisions

- **Per-entry symlinks, local directory.** `link_ssh_dir <src>` makes
  `~/.ssh` a real directory and runs `create_symlink` for every entry in `<src>`.
  Edits to `config`, keys and `known_hosts` still land in Dropbox. Existing real
  files are backed up by `create_symlink` as for every other dotfile.
- **Skip `agent/`.** It holds machine-local Unix sockets; syncing them is
  meaningless, and linking it would re-route the agent into CloudStorage.
- **Rejected: Full Disk Access for `/usr/bin/ssh-agent`.** It works only after
  a manual System Settings step on every machine, and it grants a system binary
  access to all protected data. It is not scriptable.
- **Rejected: rsync copy.** It breaks the single synced copy: edits would not
  flow back to Dropbox.
- **Dry run.** While `~/.ssh` is still a directory symlink, `create_symlink`
  would look through it at the source files and misreport, so dry run logs
  "Would link" lines instead.

## Trade-offs

- A file created directly in `~/.ssh` (e.g. a new key from `ssh-keygen -f
  ~/.ssh/x`) stays local and is not synced. To sync it, create it in the source
  and re-run `setup.sh`, which links new entries.
- `ssh-keygen -R` rewrites `known_hosts` by rename, which replaces the link with
  a local file. Normal `ssh` appends to it through the link.
