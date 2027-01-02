# Design

## Tags
- `grok` is an opt-in profile tag, listed with the agents in `machines/tags`
  and added to `DOTFILES_OPTIN_PROFILES` and the load order in
  `machines/load.sh` (after `opencode`).
- `mdbai` is a new kind of tag: a tool `setup.sh` installs. mdbai reads its own
  settings from `~/.config/mdbai/.env`, so the shell needs nothing from it and
  there is no `.mdbai_profile`. It depends on Ollama through Homebrew; work2
  does not need the `ollama` tag for that.

## `.grok_profile`
- Adds `~/.grok/bin` to PATH if missing. xAI's installer also links
  `~/.local/bin/grok`, but only `.python_profile` puts `~/.local/bin` on PATH.
- Completion: `grok completions bash|zsh`, cached in
  `$XDG_CACHE_HOME/grok-completion.<shell>`, the same code as `.codex_profile`
  (5 second timeout, failure marker retried after a day or when grok changes).
- No API key: `grok login` holds the sign-in; `XAI_API_KEY` stays the owner's
  choice in `~/.bash_secrets`.

## `setup.sh` `setup_tools`
Runs after `setup_obsidian`. Reads the machine's tags through
`machines/load.sh`, as `setup_obsidian` does.
- mdbai: `brew tap abuxton/mdbai https://github.com/abuxton/mdbai`,
  `brew trust abuxton/mdbai`, `brew install mdbai`. Skipped when installed,
  warned when `brew` is missing. The owner then runs `mdbai setup` (about
  45 GB of models, so never automatic).
- grok: `curl -fsSL https://x.ai/cli/install.sh | bash`, the installer xAI
  documents. Skipped when `grok` is on PATH or in `~/.grok/bin`. The owner then
  runs `grok login`.
- A failed install warns and setup carries on.
- `DOTFILES_GROK_INSTALL_URL` overrides the installer URL, for tests.
