## ADDED Requirements

### Requirement: Agent profiles are opt-in
Agent and local model profiles SHALL load only on a machine with a tag of the same name.

#### Scenario: Untagged agent
- **WHEN** a machine does not list `codex`
- **THEN** `dotfiles_profiles` does not list `.codex_profile`

#### Scenario: Machines
- **WHEN** the machine is `home`
- **THEN** the claude, codex, copilot, gemini, opencode, ollama and apple-fm profiles load
- **WHEN** the machine is `work` or `work2`
- **THEN** only the claude and copilot agent profiles load

### Requirement: Agent config is deployed by tag
`deploy-agents.sh` SHALL link an agent's config and oh-my-zsh plugin only when the machine has that agent's tag.

#### Scenario: Default machine
- **WHEN** the machine is `default`
- **THEN** `~/.claude`, `~/.github` and the AI plugins are not deployed, and `~/.agents` and `~/AGENTS.md` are

### Requirement: Claude profiles
The Claude profile in `DOTFILES_CLAUDE_PROFILE` SHALL replace shared `agents/.claude` items with the same-named items in `agents/claude-profiles/<profile>/`.

#### Scenario: Work overlay
- **WHEN** `agents/claude-profiles/work/CLAUDE.md` exists and the machine is `work`
- **THEN** `~/.claude/CLAUDE.md` links to it; on `home` it links to `agents/.claude/CLAUDE.md`
