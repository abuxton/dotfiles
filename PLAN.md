# .dotfiles

## Prepare a new Mac {#bootstrap}
tech: bootstrap.sh + Strap hooks (script/**), Homebrew bundle, macOS defaults
files: [bootstrap.sh, script/**, macos-setup.sh, brewfile-setup.sh, .macos, .osx, init/**]
links: [setup]
- [x] Install Homebrew packages from the brew dump {#bootstrap-brew}
  tech: brewfile-setup.sh
- [x] Install Rosetta 2 on Apple Silicon {#bootstrap-rosetta}
  tech: bootstrap.sh (38b7947)
- [x] Run setup after Strap finishes {#bootstrap-strap}
  tech: script/strap-after-setup, tests/test-strap-integration.sh
- [x] Apply macOS defaults {#bootstrap-macos}
  tech: macos-setup.sh, .macos
- [x] Keep agenttrail state out of the rsync into $HOME {#bootstrap-agenttrail-exclude}
  tech: bootstrap.sh (--exclude ".agenttrail/")
  by: claude
- [~] Check and switch the macOS firewall from the shell {#bootstrap-firewall}
  tech: .osx firewall(), tests/test-osx-firewall.sh, openspec/changes/add-macos-firewall
  by: claude
  from: agent

## Link dotfiles into the home folder {#setup}
tech: setup.sh symlinks with dry-run, backups and idempotent re-runs
files: [setup.sh, migrate.sh]
needs: [bootstrap]
links: [validate]
- [x] Symlink dotfiles into $HOME with timestamped backups {#setup-link}
  tech: setup.sh
- [x] Deploy ~/.ssh as a local folder of links into Dropbox {#setup-ssh}
  tech: setup.sh:300, tests/test-setup-ssh-links.sh
- [ ] Confirm the ssh launchd agent answers after a fresh login {#setup-ssh-verify}
  from: roadmap
- [x] Migrate an existing home folder to the new layout {#setup-migrate}
  tech: migrate.sh

## Load the shell quickly and predictably {#shell}
tech: zsh + p10k, bash fallback, aliases/exports/functions, completions
files: [.zshrc, .bashrc, .bash_profile, .bash_prompt, .p10k.zsh, .aliases, .exports, .functions, .functions.d/**, .zsh.d/**, .extras, .inputrc, .fzf.*, .kubectl_completion, .hushlogin, .bash_secrets.template, machines/**]
needs: [setup]
links: [profiles]
- [x] Source ~/.extras from bash the same way as zsh {#shell-extras}
  tech: .bash_profile (bc430ea)
- [x] Split functions into topic files {#shell-functions}
  tech: .functions.d/git.sh, system.sh, productivity.sh
- [x] Add completions for untl and cht {#shell-completions}
  tech: .zsh.d/_untl, .zsh.d/_cht, tests/test-untl-completion.sh
- [ ] Detect the running shell and fall back cleanly {#shell-detect}
  from: roadmap
- [ ] Consolidate startup logic shared by .bashrc and .zshrc {#shell-consolidate}
  from: roadmap
- [x] Choose per machine which profiles and profile parts load {#shell-machines}
  tech: machines/load.sh, machines/<name>.sh, tests/test-machine-profiles.sh, openspec/changes/add-machine-profiles
  by: claude
- [ ] Name the current work Mac: setup.sh --machine work, remove /etc/resolver/consul {#shell-work-mac}
  tech: machines/work.sh, machines/work.gitconfig
  from: roadmap
- [x] Build ~/src/obsidian per machine, with agent memory everywhere and private vaults kept off the repo {#shell-obsidian}
  tech: machines/load.sh (dotfiles_obsidian_vaults), .obsidian_profile, setup.sh setup_obsidian, openspec/changes/add-obsidian-vaults
  by: claude
- [ ] Set up the new work Mac: setup.sh --machine work2, add its hostname to machines/hosts {#shell-work2-mac}
- [ ] On the new work Mac: list the work vault in ~/.config/dotfiles/obsidian and connect memory and it with Obsidian Sync {#shell-work2-obsidian}
  from: agent
  tech: machines/work2.sh
  from: roadmap

## Configure language and cloud tools {#profiles}
tech: one *_profile per ecosystem, sourced conditionally
files: [.*_profile, .pip_requirements, .ansible.cfg, common/**]
needs: [shell]
- [x] Profiles for Python, Ruby, Node, Go, Rust, uv {#profiles-lang}
  tech: .python_profile, .ruby_profile, .node_profile, .go_profile, .rust_profile, .uv_profile
- [x] AWS role, session and SSM helpers without static keys {#profiles-aws}
  tech: .aws_profile, common/bin/mk_aws, docs/AWS.md (40cbf20, 8a3814b)
- [x] Build claude shell completion from claude --help {#profiles-claude}
  tech: .claude_profile (9b113f4)
- [x] Check GitHub/GitLab status and diagnose local SSH {#profiles-git-hosts}
  tech: .github_profile, tests/test-git-hosts-status.sh, openspec/changes/add-git-hosts-status
  by: claude
- [x] Let gh use its own login instead of a stale token {#profiles-gh-login}
  tech: .github_profile (GITHUB_TOKEN no longer exported; hub() lends hub the gh token per call)
  by: claude

## Configure everyday apps {#apps}
tech: XDG configs, vim, git (SSH-signed), tmux, curl/wget
files: [.config/**, .vim/**, .vimrc, .gvimrc, .gitconfig, .gitattributes, .tmux.conf, .screenrc, .curlrc, .wgetrc, .editorconfig, .gdbinit, .cht.sh.conf, bin/**]
needs: [setup]
- [x] Sign commits and tags with the SSH ed25519 key {#apps-git-sign}
  tech: .gitconfig (9ddc29f)
- [x] Ship app configs for htop, colorls, lla, archey4 and others {#apps-config}
  tech: .config/**

## Deploy agent config and skills {#agents}
tech: deploy-agents.sh, skills-lock.json, OpenSpec, llms.txt
files: [agents/**, deploy-agents.sh, llms.txt, .opencode/**, .github/prompts/**, .skillshub/**, openspec/**, AGENTS.md, CLAUDE.md, PLAN.md, copilot-instructions.md]
needs: [setup]
- [x] Install global skills from the skills lock {#agents-skills}
- [x] Deploy only the agents and local models each Mac uses, with home and work Claude profiles {#agents-tags}
  tech: machines/tags, deploy-agents.sh, agents/claude-profiles/, tests/test-deploy-agents-tags.sh, openspec/changes/add-agent-tags
  by: claude
- [ ] Fill in the work Claude profile (settings.json, plugins, MCP servers) {#agents-claude-work}
  tech: agents/claude-profiles/work/
  from: agent
  tech: deploy-agents.sh, agents/skills-lock.json (c47b613)
- [x] Publish an llms.txt run index for agents {#agents-llms}
  tech: llms.txt (af6cfd4)
- [x] Map the repo for agenttrail {#agents-agenttrail}
  tech: PLAN.md, CLAUDE.md (imports AGENTS.md), AGENTS.md "PLAN.md and OpenSpec"
  by: claude
- [x] Keep agents/.claude/settings.json in step with the live ~/.claude/settings.json {#agents-settings-sync}
  tech: ~/.claude/settings.json symlink, deploy-agents.sh drift warning, validate-dotfiles.sh Check 3b
  by: claude
- [x] Give every agent the same working practice as CLAUDE.md {#agents-shared-practice}
  tech: agents/AGENTS.md, agents/.github/copilot-instructions.md, agents/.claude/CLAUDE.md
  by: claude
- [x] Install Grok Build on the home Mac and mdbai on the new work Mac, by tag {#agents-grok-mdbai}
  tech: machines/tags (grok, mdbai), .grok_profile, setup.sh setup_tools, openspec/changes/add-grok-and-mdbai
  by: claude
- [ ] On the new work Mac: run setup.sh, then mdbai setup (about 45 GB) {#agents-work2-mdbai}
  tech: openspec/changes/add-grok-and-mdbai tasks 1.6

## Check the install {#validate}
tech: validate-dotfiles.sh, shell tests, pre-commit, GitHub Actions
files: [validate-dotfiles.sh, tests/**, .github/workflows/**, .pre-commit-config.yaml, Makefile]
needs: [setup]
- [x] Validate the deployed dotfiles {#validate-script}
  tech: validate-dotfiles.sh
- [x] Check that agent config is still linked into $HOME {#validate-agent-links}
  tech: validate-dotfiles.sh (Check 3b)
  by: claude
- [x] Run validation at the end of setup {#validate-setup}
  tech: setup.sh:590
- [x] Run validation in CI {#validate-ci}
  tech: .github/workflows/validate-dotfiles.yml
- [x] Test zsh startup and DNS helpers {#validate-tests}
  tech: tests/test-zsh-startup.sh, tests/test-osx-dns.sh

## Explain how it all fits together {#docs}
kind: knowledge
tech: README, docs/**, diagrams
files: [README.md, CONTRIBUTING.md, CHANGELOG.md, docs/**, assets/**]
links: [bootstrap, setup, shell, profiles]
- [x] Document deployment, profiles and shell load order {#docs-guides}
  tech: docs/DEPLOYMENT.md, docs/PROFILE_GUIDE.md, docs/SHELL_CONFIGURATION.md
- [x] Draw the bootstrap order diagram {#docs-diagram}
  tech: docs/diagrams/bootstrap-order.svg (2e3d0b7)
- [ ] Tag a release for the refactored dotfiles {#docs-release}
  from: roadmap

## decisions
- 2026-12-22: backfilled PLAN.md from code and git log (agenttrail init). Statuses cite files or commits. openspec refactor-macos-deployment-design lists CI and setup validation as open, but both exist in code (.github/workflows/validate-dotfiles.yml, setup.sh:590), so they are marked [x] here; that change's tasks.md is stale.
- 2026-12-22: .claude/settings.local.json hooks from init stay local (globally gitignored); the global SessionStart hook launches the board. It lives in agents/.claude/settings.json, which ~/.claude/settings.json links to again: the link had been replaced by a regular file, so the repo copy was brought up to the live superset before re-linking.
- 2026-12-22: CLAUDE.md imports AGENTS.md (@AGENTS.md) instead of carrying its own copy of the convention, so Claude Code also gets the OpenSpec guide. OpenSpec changes stay the unit of work; PLAN.md tasks point at them via tech: lines (see AGENTS.md "PLAN.md and OpenSpec").
- 2026-12-23: agents/.claude/CLAUDE.md, agents/AGENTS.md and agents/.github/copilot-instructions.md carry the same working practice (Claude, agent-neutral and Copilot wording). A change to one is made to the other two in the same commit. The Copilot file writes the rules out in full rather than pointing at ~/AGENTS.md.
- 2026-12-27: per-machine config lives in machines/ (a task under shell, not a new component: it is the shell's loading rules). A machine is named once in ~/.config/dotfiles/machine (or $DOTFILES_MACHINE, else a machines/hosts hostname pattern, else default) instead of matching the hostname in .zshrc and .bash_profile. machines/<name>.sh sets DOTFILES_SKIP (whole profiles) and DOTFILES_TAGS (parts of profiles, via dotfiles_has). machines/<name>.gitconfig is included by .gitconfig for machine-only git settings and identity. Machines: home (this Mac) and work (new work Mac: no bob, instruqt, openai, consul, nomad or Vault Radar). Paths use $HOME so the username can differ.
- 2026-12-27 (grilling session): three machines. home (this Mac) and work2 (new work Mac) get no Bob, Instruqt, Vault Radar, Nomad or Consul; work (abuxton-VC9K654WF7) gets them. default is minimal and machines opt in by tag: a tag named after a profile loads it (bob, instruqt, openai, atlasssian, perl, rust); other tags switch parts of profiles. Tags are listed in machines/tags. lv426 is the home AWS default (DOTFILES_AWS_PROFILE). hashiqube, tfx install and hashicorp_ipv6_disable removed; ipv6 is a general .osx command.
- 2026-12-27 (agent tags): agents and local models are opt-in tags (claude, codex, copilot, gemini, opencode, ollama, apple-fm); deploy-agents.sh deploys only tagged agents. Claude has home and work profiles as overlays in agents/claude-profiles/<profile>/ on top of agents/.claude, chosen by DOTFILES_CLAUDE_PROFILE. One profile per Mac, so ~/.claude stays the config dir (no CLAUDE_CONFIG_DIR). codex is separate from the openai (personal key) tag.
- 2026-12-28 (Obsidian vaults): the repo is public, so it names only the agent-memory vault and public vault repos. Private vaults (writing, work, private doc repos) are listed per Mac in the untracked ~/.config/dotfiles/obsidian. Sync vaults are created as folders and connected by hand in Obsidian. OBSIDIAN_VAULT_PATH moves from .exports to .obsidian_profile and is set only once the vault has notes.
- 2027-01-02 (grok and mdbai): grok is an agent tag, on home only; it loads .grok_profile (~/.grok/bin on PATH, cached completion). mdbai is an install-only tag, on work2 only; it has no profile. setup.sh installs a tagged tool that is missing: mdbai from the abuxton/mdbai tap, grok with xAI's installer (x.ai/cli/install.sh). It never runs `mdbai setup` (about 45 GB of models); it prints that step. Home keeps the mdbai it already has, untagged.
