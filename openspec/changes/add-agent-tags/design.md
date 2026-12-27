# Design: agent and local model tags

- **Same mechanism as the other tags.** Agent names join
  `DOTFILES_OPTIN_PROFILES` in `machines/load.sh`; the tag loads
  `~/.<tag>_profile`. Listed in `machines/tags`.
- **codex is not openai.** `openai` stays the personal API key, so a work Mac
  can have Codex without it.
- **deploy-agents.sh** sources `machines/load.sh` and maps each config dir or
  plugin to a tag (`.claude`/claude, `.github`/copilot, `.opencode`/opencode,
  `.bob`/bob, codex, gemini). Untagged ones are listed as "not deployed"; their
  existing links are left alone. `~/.agents` and `~/AGENTS.md` are shared and
  always linked.
- **Claude profiles as overlays, not CLAUDE_CONFIG_DIR.** Each Mac has one
  profile (decided in the grilling session), so `~/.claude` stays the config
  dir and hooks that name it keep working. `merge_items` takes a same-named
  item from `agents/claude-profiles/<profile>/` over the shared one; README.md
  there is not linked.
- **Gemini key.** `.gemini_profile` reads `GOOGLE_API_KEY` from
  `~/Dropbox/profile/google/.env` (only if readable) into `GEMINI_API_KEY`, and
  sets `NANOBANANA_API_KEY` from it for the Nano Banana extension.
- **Installs stay manual.** The CLIs come from Homebrew; the profiles do
  nothing when their command is missing.
