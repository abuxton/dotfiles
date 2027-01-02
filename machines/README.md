# machines

Per-machine settings: which profiles, and which parts of profiles, load on
each Mac. `.zshrc` and `.bash_profile` source `load.sh` from the repo
(`~/.dotfiles`, or `$DOTFILES_DIR`); nothing here is copied into `$HOME`.

Everyday profiles (clouds, containers, Vagrant, Terraform, languages, editors)
load on every Mac. Everything else is opt-in: a Mac gets it only if its file
lists the tag.

| File | Purpose |
|---|---|
| `load.sh` | Works out the machine name, loads its settings, defines `dotfiles_profiles`, `dotfiles_has`, `dotfiles_machine` and `dotfiles_unknown_tags` |
| `default.sh` | What every machine starts from: everyday profiles, no tags |
| `<name>.sh` | One machine: `DOTFILES_TAGS` (what it opts in to), `DOTFILES_SKIP` (everyday profiles it drops), and values such as `DOTFILES_AWS_PROFILE` |
| `<name>.gitconfig` | Machine-only git settings, included last by `.gitconfig` |
| `tags` | Every tag and what it turns on |
| `hosts` | Hostname patterns for machines that have not been named yet |

## Machines

| Machine | Hostname | Opts in to |
|---|---|---|
| `home` | `abuxton-Home-Macbook-Pro` | `openai`, `octoprint`; agents `claude` (home profile), `codex`, `copilot`, `gemini`, `opencode`, `grok`; local models `apple-fm`, `ollama`; AWS default `lv426` |
| `work` | `abuxton-VC9K654WF7` | `bob`, `instruqt`, `atlasssian`, `consul`, `nomad`, `vault-ent`, `ghe`, `hashicorp-work`; agents `claude` (work profile), `copilot`; Vault Radar git hooks |
| `work2` | new work Mac, not known yet | `mongodb`, `mdbai`; agents `claude` (work profile), `copilot` |
| `default` | anything else | nothing |

## Agents and local models

The agent tags (`claude`, `codex`, `copilot`, `gemini`, `opencode`, `grok`) and
local model tags (`ollama`, `apple-fm`) load `~/.<tag>_profile`, and
`deploy-agents.sh` links only the tagged agents' config: `claude` gets
`~/.claude` and its oh-my-zsh plugin, `copilot` gets `~/.github`, `opencode`
gets `~/.opencode`, and `codex` and `gemini` get their plugins. `~/.agents`
and `~/AGENTS.md` are shared by every agent and always linked.

`setup.sh` installs two tagged tools when they are missing:

- `grok` (home): xAI's Grok Build CLI, with `curl -fsSL https://x.ai/cli/install.sh | bash`.
  `.grok_profile` puts `~/.grok/bin` on PATH and caches completion. Then run `grok login`.
- `mdbai` (work2): offline MongoDB AI, with `brew tap abuxton/mdbai https://github.com/abuxton/mdbai`,
  `brew trust abuxton/mdbai` and `brew install mdbai`. It has no profile. Then run
  `mdbai setup`, which downloads the models and docs (about 45 GB); setup never runs it for you.

`DOTFILES_CLAUDE_PROFILE` (`home` or `work`) picks the Claude Code profile:
items in `agents/claude-profiles/<profile>/` replace the shared items of the
same name in `agents/.claude/`. See
[agents/claude-profiles/README.md](../agents/claude-profiles/README.md).

## Obsidian vaults

`setup.sh` creates `~/src/obsidian/` and a folder for each Obsidian Sync
vault, and clones vaults kept in git. `obsidian_vaults` shows them in a shell.

- **Agent memory:** `DOTFILES_OBSIDIAN_MEMORY` (the `memory` vault on home,
  work and work2). `OBSIDIAN_VAULT_PATH` is exported only once it has notes.
- **Public vault repos:** `DOTFILES_OBSIDIAN_REPOS` (OWNER/REPO), e.g.
  `abuxton/obsidian-vault-hashicorp` on work.
- **Private vaults:** never in this repo. List them on each Mac in
  `~/.config/dotfiles/obsidian` (untracked, mode 600, created by `setup.sh`):

  ```text
  sync NAME          # ~/src/obsidian/NAME, an Obsidian Sync vault
  repo OWNER/REPO    # a private vault repo, cloned to ~/src/github.com/OWNER/REPO
  ```

A Sync vault starts as an empty folder. Open it in Obsidian (Open folder as
vault), then Settings → Sync, and connect it to the remote vault.

## Name a machine

```sh
bash ~/.dotfiles/setup.sh --machine work
```

This writes `work` to `~/.config/dotfiles/machine` and links
`~/.config/dotfiles/machine.gitconfig` to `machines/work.gitconfig`. Without
`--machine`, `setup.sh` uses `machines/hosts` and saves the name it finds.
Run `dotfiles_machine` in a shell to see the result. For one shell only:
`DOTFILES_MACHINE=work zsh`.

## Tags

A tag named after an opt-in profile (`bob`, `instruqt`, `openai`,
`atlasssian`, `perl`, `rust`) loads `~/.<tag>_profile`. Other tags turn on
parts of profiles, which test them:

```sh
# .hashicorp_profile
if dotfiles_has consul; then
	alias consul-ent=...
fi
```

To add a tag: list it in `tags` with one line on what it does, wrap the part
in `dotfiles_has`, and add it to the machines that should have it:
`DOTFILES_TAGS="$DOTFILES_TAGS consul"`. `dotfiles_machine` and
`tests/test-machine-profiles.sh` report tags missing from `tags`, so a typo
doesn't fail silently.

To make another profile opt-in, add its name to `DOTFILES_OPTIN_PROFILES` in
`load.sh` and to `tags`. To drop an everyday profile on one Mac, add it to
that Mac's `DOTFILES_SKIP`.

## Add a machine

Copy `work2.sh` (and `work2.gitconfig`) to `<name>.sh`, set its tags, add its
hostname to `hosts` if you know it, and run `setup.sh --machine <name>` on
that Mac. Names use letters, digits, `-` and `_`.
