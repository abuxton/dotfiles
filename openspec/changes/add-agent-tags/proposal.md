# Proposal: agent and local model tags

## Why
Every Mac loaded the Claude profile and got every agent's config from
`deploy-agents.sh`, whether or not it used that agent. The work Macs need a
different Claude Code setup from the home Mac, and the local model helpers
(apfel) were sourced from `~/.extras`, outside the machine settings.

## What changes
- Tags for agents (`claude`, `codex`, `copilot`, `gemini`, `opencode`) and
  local models (`ollama`, `apple-fm`), opt-in like the other profile tags.
- New profiles: `.codex_profile`, `.copilot_profile`, `.gemini_profile`
  (Gemini key and Nano Banana), `.opencode_profile`, `.ollama_profile`;
  `.osx_apfel_profile` becomes `.apple-fm_profile`.
- `deploy-agents.sh` links config and oh-my-zsh plugins only for tagged agents.
- `DOTFILES_CLAUDE_PROFILE` (`home`/`work`) lays
  `agents/claude-profiles/<profile>/` over `agents/.claude`.
- Machines: home gets every agent; work and work2 get Claude (work) and Copilot.

## Who benefits
The owner: each Mac carries only the agents it uses, and the work Macs can
have their own Claude Code settings.
