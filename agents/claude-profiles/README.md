# Claude Code profiles

Each Mac sets `DOTFILES_CLAUDE_PROFILE` in `machines/<name>.sh` (`home` or
`work`). `deploy-agents.sh` links everything in `agents/.claude/` into
`~/.claude/`, but an item in `agents/claude-profiles/<profile>/` with the same
name replaces the shared one, and new items are added. README.md files here
are not linked.

So, to give the work Macs their own settings, put a full `settings.json` (or
`CLAUDE.md`) in `work/`; it replaces the shared copy on those Macs only.

The login is per Mac (Claude Code keeps it in the macOS keychain), so each
Mac signs in to its own account with `claude /login`.
