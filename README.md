# Dotfiles

[![Awesome](https://awesome.re/badge.svg)](https://awesome.re)
[![Validate Dotfiles](https://img.shields.io/github/actions/workflow/status/abuxton/dotfiles/validate-dotfiles.yml?branch=main&label=validate)](https://github.com/abuxton/dotfiles/actions/workflows/validate-dotfiles.yml)
[![License](https://img.shields.io/github/license/abuxton/dotfiles)](https://github.com/abuxton/dotfiles/blob/main/LICENSE-MIT.txt)
[![Top Language](https://img.shields.io/github/languages/top/abuxton/dotfiles?logo=gnubash&logoColor=white)](https://github.com/abuxton/dotfiles)
[![Last Commit](https://img.shields.io/github/last-commit/abuxton/dotfiles)](https://github.com/abuxton/dotfiles/commits/main)
[![macOS](https://img.shields.io/badge/macOS-optimized-000000?logo=apple&logoColor=white)](https://github.com/abuxton/dotfiles)
[![ZSH](https://img.shields.io/badge/shell-zsh-F15A24?logo=zsh&logoColor=white)](https://www.zsh.org)

**macOS-first dotfiles with ZSH as the primary shell and simplified Bash support.**
Idempotent setup scripts, modular language/cloud profiles, Homebrew bundle
helpers, optional macOS preferences, and AI agent (OpenSpec) configuration.

[![dotfiles cast](./assets/asciinema/dotfiles-session.gif)](./assets/asciinema/dotfiles-session.gif)

> **Warning:** If you want to try these dotfiles, fork the repository first,
> review the code, and remove anything you don't want. Don't blindly use my
> settings unless you know what that entails. Use at your own risk!

## Contents

- [Quick Start](#quick-start)
- [Running with an AI agent](#running-with-an-ai-agent)
- [The setup scripts](#the-setup-scripts)
- [Strap integration](#strap-integration)
- [Homebrew](#homebrew)
- [Optional macOS preferences](#optional-macos-preferences)
- [AI agent configuration](#ai-agent-configuration)
- [Shell configuration](#shell-configuration)
- [Utilities](#utilities)
- [Validation, tests and troubleshooting](#validation-tests-and-troubleshooting)
- [Documentation](#documentation)

## Quick Start

```bash
git clone https://github.com/abuxton/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
bash bootstrap.sh       # 1. git pull, oh-my-zsh, rsync dotfiles into $HOME
bash setup.sh           # 2. symlinks, profiles, directories, secrets template
                        #    on a second Mac: bash setup.sh --machine work
bash deploy-agents.sh   # 3. AI agent configs, global skills, oh-my-zsh AI CLI plugins
./validate-dotfiles.sh  # verify
```

The repository always lives at `~/.dotfiles`: the shell loads `machines/` from
there (`DOTFILES_DIR` overrides it). A symlink to it elsewhere, such as
`~/src/dotfiles` for editing, is fine; `setup.sh` resolves it so the links in
`$HOME` point at `~/.dotfiles`.

Every script accepts `--dry-run` to preview changes. To update an existing
machine, re-run `setup.sh` and `deploy-agents.sh`; re-run `bootstrap.sh` only
when you intend to overwrite home-directory copies with the repository versions.

## Running with an AI agent

[`llms.txt`](./llms.txt) is a short index for coding agents such as Claude
Code, GitHub Copilot and OpenAI Codex. It follows the
[llms.txt](https://llmstxt.org/) convention: a summary, the run order, rules for
agents, and links to every script and document an agent needs. Point an agent
at it to run, preview or validate this repository:

```text
Read ~/.dotfiles/llms.txt and set up this Mac with it. Preview each step first.
```

An agent that only has the repository URL can fetch
`https://raw.githubusercontent.com/abuxton/dotfiles/main/llms.txt` instead.

| File | Read by | Answers |
|------|---------|---------|
| `llms.txt` | Any agent you point at it | How do I **run** these dotfiles? |
| [`AGENTS.md`](./AGENTS.md) | Agents working in the repository | How do I **change** these dotfiles (OpenSpec)? |
| [`CLAUDE.md`](./CLAUDE.md) | Claude Code in the repository | Imports `AGENTS.md` |
| [`PLAN.md`](./PLAN.md) | You, and agents keeping it current | What are the **parts** of these dotfiles, and what is done? |

The agent runs `--dry-run` previews, `./validate-dotfiles.sh`, the `tests/`
scripts and, once you approve, `deploy-agents.sh --force`. It hands you the
steps that need sudo, Touch ID or a typed confirmation: `bootstrap.sh`,
`setup.sh`, the `script/` adapters, `macos-setup.sh --apply` and `migrate.sh`.
In Claude Code, run one of these in the session by typing `! <command>`.
Restart the agent after `deploy-agents.sh`, which replaces its configuration.

`bootstrap.sh` excludes `llms.txt`, `*.md` and `.agenttrail/` from its rsync,
so none of them is copied into `$HOME`.

To watch agents work on the repository, run `npx agenttrail` in `~/.dotfiles`.
It draws `PLAN.md` as a live map in your browser and shows Claude Code and
Codex sessions from their local logs. It only reads; see the PLAN.md section
of [`AGENTS.md`](./AGENTS.md).

## The setup scripts

| Script | When to run | Re-runnable | Options |
|--------|-------------|-------------|---------|
| `bootstrap.sh` | New machine, or to force-refresh deployed copies | Yes, but rsync **overwrites** files in `$HOME` | `--dry-run`, `--force`/`-f`, `--skip-npm` |
| `setup.sh` | After bootstrap, and any time to reconfigure | Yes (idempotent) | `--dry-run`, `--skip-brew`, `--machine NAME` |
| `deploy-agents.sh` | After setup, and any time to update agent configs | Yes (idempotent) | `--dry-run`, `--force`/`-f`, `--skip-skills`, `--skills-agent`, `--enable-zsh-plugins`, `--verbose` |
| `migrate.sh` | Moving an old bootstrap-only install to the current workflow | Yes | `--dry-run`, `--auto` |

**`bootstrap.sh`**: repository sync and initial deployment

- Ensures the Xcode Command Line Tools are present, then runs `git pull origin main`
- Installs Oh My Zsh if missing
- Copies dotfiles into `$HOME` with `rsync` (excludes `.git`, docs, scripts,
  agent directories, `.macos`, `*.md`, licences, and files that `setup.sh`
  manages as symlinks)
- Installs global npm packages, unless `--skip-npm` is given (Strap uses this
  because Node isn't installed until Homebrew Bundle runs)

**`setup.sh`**: local environment configuration

1. Creates `~/.functions.d/` and `~/.config/`
2. Creates `~/.bash_secrets` from the template with `600` permissions
3. Symlinks dotfiles and profiles, plus convenience links (`~/.dotfiles`, `.ssh`)
4. Copies function modules into `~/.functions.d/`
5. Offers optional Homebrew install and Brewfile install (skipped with `--skip-brew`)
6. Runs validation, enables Touch ID for `sudo` and checks FileVault

Existing files are backed up to `~/.dotfiles.backup` before they are replaced.

**`deploy-agents.sh`**: AI agent deployment (see [AI agent configuration](#ai-agent-configuration))

**`migrate.sh`**: backs up existing config, updates the repository, runs
`setup.sh`, validates, and offers to migrate custom functions and secrets. See
[docs/MIGRATION.md](./docs/MIGRATION.md).

### How it runs on a new Mac

[![Bootstrap order: entry, bootstrap.sh, setup.sh, deploy-agents.sh, after Homebrew, every new zsh](./docs/diagrams/bootstrap-order.svg)](./docs/diagrams/README.md)

Read the lanes top to bottom and each lane left to right. The Entry lane
shows the three ways in: Strap, a manual clone, or an AI agent reading
[`llms.txt`](#running-with-an-ai-agent). Every box is one
script step or function, in the order it is **called**, which is not always the
order it is declared. Edge labels show the flags (`--skip-npm`, `--skip-brew`,
`--force`) and prompts that gate each hand-off. The diagram follows the
[Strap](#strap-integration) path; a manual run also installs npm globals inside
`bootstrap.sh` and lets `setup.sh` offer Homebrew.

For per-step explanations and links to the exact source lines, open the
interactive version locally with `open docs/diagrams/bootstrap-order.html`.
[docs/diagrams/README.md](./docs/diagrams/README.md) explains how to read it
and how to update and review it when the setup scripts change.

## Strap integration

[Strap](https://github.com/MikeMcQuaid/strap) automatically looks for an
executable `script/setup` after cloning this repository, and runs
`script/strap-after-setup` after installing the linked Homebrew Bundle. The
repository keeps its explicit three-stage workflow and provides adapters for
Strap:

```text
script/setup
  ├─ bootstrap.sh --force --skip-npm
  ├─ setup.sh --skip-brew
  └─ deploy-agents.sh --force

Strap → brew bundle --global
  └─ script/strap-after-setup
       ├─ npm globals (add-gitignore), now that Node exists
       ├─ macos-setup.sh --apply   (only with --apply-macos)
       └─ validate-dotfiles.sh     (last, so it checks the final state)
```

`--skip-brew` prevents `setup.sh` from competing with Strap over Homebrew
package ownership. The adapters support manual rehearsal:

```bash
./script/setup --dry-run
./script/setup --do-nothing
./script/strap-after-setup --do-nothing
./script/strap-after-setup --apply-macos   # also apply macOS preferences
```

## Homebrew

The Brewfile is **not** stored in this repository. `brewfile-setup.sh` manages
it in a separate location, configurable with environment variables:

| Variable | Default |
|----------|---------|
| `BREW_HOME` | `~/.homebrew` |
| `BREWFILE` | `$BREW_HOME/Brewfile` |
| `BREW_REPO_URL` | `https://github.com/<user>/homebrew-brewfile` |

```bash
source brewfile-setup.sh
brew_install_from_file             # install everything in $BREWFILE
brew_list_installed                # show installed packages
brew_add_to_brewfile <package>     # add a package
brew_remove_from_brewfile <pkg>    # remove a package
```

`.brew_profile` also defines `brew-dump`, which writes the current machine's
packages to `Brewfile.<machine>`, and `brewfile-setup.sh` uses
`$BREW_HOME/Brewfile.<machine>` instead of `Brewfile` when it exists. Under Strap, `~/.Brewfile` is linked and
installed by `brew bundle --global` instead. See
[docs/PACKAGE_MANAGER_GUIDE.md](./docs/PACKAGE_MANAGER_GUIDE.md).

## Optional macOS preferences

The `.macos` script contains personal Finder, Dock, Safari, Mail, Spotlight,
power, and development-tool preferences. Strap doesn't apply these settings
automatically. Use the wrapper to review or apply them explicitly:

```bash
./macos-setup.sh --dry-run
./macos-setup.sh --do-nothing
./macos-setup.sh --apply
./macos-setup.sh --apply --phase finder --phase spotlight
```

Every mode starts with a read-only pre-flight report (macOS version, firewall
state, sudo, Full Disk Access). `--apply` refuses to start on blockers, asks
you to type `apply` (or pass `--yes`), and exports every preference domain a
phase touches to `~/.macos-backups/<timestamp>/` with a generated `restore.sh`.
A failing command is reported without aborting the rest of its phase, and the
run stops before the next phase unless `--keep-going` is given.

Phases run in order, and each is validated before the next:

```text
security -> UI -> power -> Finder -> Safari -> Spotlight
          -> development tools -> applications
```

The terminal running `--apply` needs Full Disk Access (System Settings →
Privacy & Security → Full Disk Access) for the `ui`, `safari` and
`applications` phases, because modern macOS sandboxes Safari, Mail and
accessibility preferences.

The audit removed settings that were unsafe or tied to retired macOS behaviour:
disabling Launch Services quarantine, bypassing disk-image verification,
forcing sleep/hibernation state, editing the Dropbox application bundle,
loading retired launch daemons, Safari Java/plugin flags, full Spotlight
rebuilds, local-backup disabling, and Twitter/Tweetbot settings. Optional
application preferences are applied only when the related application or
configuration file is present.

`.macos` is excluded from `bootstrap.sh`'s rsync. It stays inside the checkout
and runs only through `macos-setup.sh`, so a macOS phase run can't be mistaken
for a normal dotfile deployment. Existing `~/.macos` files from older
bootstraps are not deleted automatically.

## AI agent configuration

`deploy-agents.sh` symlinks agent configuration from `agents/` into `$HOME`.
`~/.agents/` and `~/.claude/` stay real directories, because they hold
per-device state such as installed skills, sessions and history. The script
links each repo-managed item into them instead of replacing the whole folder.

| Target | Source | Purpose |
|--------|--------|---------|
| `~/skills-lock.json` | `agents/skills-lock.json` | Global skills lock for this device |
| `~/.agents/<item>` | `agents/.agents/<item>` | Agent-wide `settings.json` |
| `~/.claude/<item>` | `agents/.claude/<item>` | Claude Code `settings.json`, `CLAUDE.md` |
| `~/.bob/` | `agents/.bob/` | IBM Bob configuration (optional, gitignored) |
| `~/.github/` | `agents/.github/` | GitHub Copilot `copilot-instructions.md` |
| `~/AGENTS.md` | `agents/AGENTS.md` | Agent workflow guide |

Because `~/.claude/settings.json` is a symlink, changes Claude Code makes to
it (plugins, hooks, `/config`) land in `agents/.claude/settings.json` and show
up in `git status`. Commit them like any other change. Some tools save
settings by writing a new file over the old one, which turns the symlink back
into a regular file with changes only in `$HOME`. `./validate-dotfiles.sh`
reports that, and `deploy-agents.sh` prints a `diff` command to merge them
before it re-links.

### Global skills

`agents/skills-lock.json` lists the skills every AI agent on the device
should have. It is a [`skills`](https://github.com/vercel-labs/skills) CLI
lock, with `$HOME` as the project. After linking it, the script runs:

```bash
cd ~ && npx skills install --agent claude-code
```

This restores each skill into `~/.agents/skills/`, which Codex, Copilot,
OpenCode, Cursor and Gemini CLI read, and links it into `~/.claude/skills/`.
Pass `--skills-agent <name>` (repeatable) to link other agents, or
`--skip-skills` to skip the install. Requires Node.js 22.20+.

#### Maintaining the lock

Run every `skills` command **from `$HOME` and without `-g`**. In `~`, the CLI
treats your home folder as the project, so it reads and writes
`~/skills-lock.json`, which is the repo's lock. `-g` writes to a separate
global lock (`~/.agents/.skill-lock.json`) that this repo doesn't track.

| Task | Command (from `~`) |
|------|--------------------|
| Add a skill | `npx skills add <owner/repo> --skill <name>` |
| Remove a skill | `npx skills remove <name>` |
| Check for upstream changes | `npx skills check` |
| Update to latest upstream | `npx skills update` |
| List what's installed | `npx skills list` |
| Restore on a new machine | `bash ~/.dotfiles/deploy-agents.sh` |

Every change lands in `agents/skills-lock.json` through the symlink, so
commit it on a branch afterwards:

```bash
cd ~/.dotfiles && git switch -c chore/skills-<what> origin/main
git add agents/skills-lock.json && git commit -m "chore(agents): <what>"
```

If `deploy-agents.sh` reports `Failed to restore <skill>`, the skill was
renamed or removed upstream. Run `npx skills remove <skill>` from `~` and
add its replacement if there is one.

It also syncs [ohmyzsh-ai-cli-plugins](https://github.com/abuxton/ohmyzsh-ai-cli-plugins)
and links the `claude`, `codex` and `gemini` plugins into
`~/.oh-my-zsh/custom/plugins/`. Pass `--enable-zsh-plugins` to add them to the
`plugins` array in `~/.zshrc`; otherwise the script warns if they aren't enabled.

Included skills cover the OpenSpec workflow (`openspec-new-change`,
`openspec-apply-change`, `openspec-explore`, `openspec-verify-change`,
`openspec-archive-change`, …), Git workflow (branching, conventional commits,
PRs, releases) and domain-specific topics. Read `~/AGENTS.md` after deployment
for the full workflow. This repository's own changes are tracked in
[`openspec/`](./openspec).

```bash
ls -la ~/.agents/
cat ~/AGENTS.md
```

## Shell configuration

- **ZSH (primary):** Oh My Zsh with the Powerlevel10k theme, fzf and iTerm2 integration
- **Bash (simplified):** the same core files and profiles, without zsh-only features

### Load order

Both `.zshrc` and `.bash_profile` source files in this order. Missing files are
skipped, and later files win when they set the same variable.

1. **Framework** (zsh only): Oh My Zsh, then `~/.p10k.zsh`
2. **Core files:** `~/.path`, `~/.exports`, `~/.aliases`, `~/.functions`,
   `~/.extras`, `~/.osx` (Bash also loads `~/.bash_prompt` and the
   uncommitted `~/.extra`)
3. **Function modules:** `~/.functions.d/*.sh`, alphabetically
4. **Secrets:** `~/.bash_secrets`
5. **Profiles**, in the order set by `dotfiles_profiles` in
   [machines/load.sh](./machines/load.sh): `brew`, `python`, `ruby`, `go`,
   `rust`, `node`, `perl`, `aws`, `azure`, `gcloud`, `docker`, `kubernetes`,
   `vault`, `terraform`, `openai`, `claude`, `instruqt`, `bob`, `vscode`,
   `atlasssian`, `hashicorp`, `rancher`, `vagrant`, `github`, `untl`

Profiles are files named `~/.<name>_profile`. Bash leaves out the zsh-only
`python`, `node` and `perl` profiles.

### Machines

Each Mac has a name, and [machines/](./machines/README.md) holds its settings:
which profiles it skips (`DOTFILES_SKIP`), which parts of profiles it turns on
(`DOTFILES_TAGS`, tested with `dotfiles_has`), and its own git settings and
identity (`machines/<name>.gitconfig`, included last by `.gitconfig`).

Everyday profiles (clouds, containers, Vagrant, Terraform, languages, editors)
load everywhere. A machine opts in to the rest with tags, all listed in
[machines/tags](./machines/tags): a tag named after a profile (`bob`,
`instruqt`, `openai`, `atlasssian`, `perl`, `rust`) loads it, and other tags
turn on parts of profiles. Agents (`claude`, `codex`, `copilot`, `gemini`,
`opencode`, `grok`) and local models (`ollama`, `apple-fm`) are tags too, and
`deploy-agents.sh` deploys only the tagged agents' config. `setup.sh`
installs two tagged tools when they are missing: `grok` (xAI's Grok Build CLI)
and `mdbai` (offline MongoDB AI, from the `abuxton/mdbai` tap).

| Machine | Opts in to |
|---|---|
| `home` (`abuxton-Home-Macbook-Pro`) | `openai`, `octoprint`; agents `claude` (home), `codex`, `copilot`, `gemini`, `opencode`, `grok`; local models `apple-fm`, `ollama`; AWS default `lv426` |
| `work` (`abuxton-VC9K654WF7`) | `bob`, `instruqt`, `atlasssian`, `consul`, `nomad`, `vault-ent`, `ghe`, `hashicorp-work`; agents `claude` (work), `copilot`; Vault Radar git hooks |
| `work2` (new work Mac) | `mongodb`, `mdbai`; agents `claude` (work), `copilot` |
| `default` (not named) | nothing |

Name a Mac once with `bash setup.sh --machine work`. Until then
`machines/hosts` matches the hostname, and anything else is `default`. Run
`dotfiles_machine` to see what applies, or `DOTFILES_MACHINE=work zsh` to try
another machine's settings in one shell. `dotfiles_machine` also warns about
tags missing from `machines/tags`.

`setup.sh` also builds `~/src/obsidian/`: the agent-memory vault (set in the
machine file, exported as `OBSIDIAN_VAULT_PATH` once it has notes), public
vault repos, and the private vaults listed only on the Mac in
`~/.config/dotfiles/obsidian`. See [machines/README.md](./machines/README.md#obsidian-vaults). Paths use `$HOME`, so the account
name can differ between Macs.

See [docs/SHELL_CONFIGURATION.md](./docs/SHELL_CONFIGURATION.md) for detail and
[docs/PROFILE_GUIDE.md](./docs/PROFILE_GUIDE.md) /
[docs/PROFILE_TEMPLATE.md](./docs/PROFILE_TEMPLATE.md) for writing a new profile.

### Secrets

`setup.sh` creates `~/.bash_secrets` from `.bash_secrets.template` with `600`
permissions. Put API keys and tokens there rather than in a tool profile:

```bash
vim ~/.bash_secrets
ls -la ~/.bash_secrets   # should be -rw-------
```

`.bash_secrets` is git-ignored and must never be committed. If a tool profile
does hold a token, `chmod 600` it.

### Troubleshooting profiles

- **Variable not set:** check the file exists and is readable, then `exec zsh`
- **Unexpected value:** a later file in the load order overrides it. Find it with
  `grep -l "VARIABLE=" ~/.*_profile ~/.exports ~/.extras ~/.bash_secrets`
- **Profile ignored on one machine:** run `dotfiles_machine` and check `DOTFILES_SKIP` and `DOTFILES_TAGS` in `machines/<name>.sh`

## Utilities

### Function modules

| Module | Functions |
|--------|-----------|
| `git.sh` | `git_current_branch`, `git_recent_branches`, `git_status`, `git_root`, `git_stash_timestamp` |
| `system.sh` | `mkd`, `rm_dsstore`, `lsd`, `dus`, `ff`, `backup` |
| `productivity.sh` | `todo`, `done_todo`, `timer`, `reset_terminal` |

See [.functions.d/README.md](./.functions.d/README.md).

### macOS DNS

After loading `.osx` in Bash or Zsh, use `dns` to configure the Wi-Fi network
service (administrator authentication may be required):

```bash
dns --show                         # Show manually configured DNS servers
dns --cloudflare                   # Cloudflare, unfiltered (default)
dns --cloudflare --malware         # Cloudflare malware filtering
dns --google                       # Google Public DNS
dns --opendns                      # OpenDNS
dns --automatic                    # Clear manual DNS and use network-provided DNS
dns --reset                        # Restore and delete the saved DNS backup
dns --google --service "Ethernet"  # Choose another network service
dns                                # Show help (also: dns help, dns -h, dns --help)
```

`--unfiltered` can be given explicitly with `--cloudflare`. Before the first
change, `dns` saves the service's current manual DNS settings in
`~/.config/dns/`. Further changes warn and ask for confirmation (default no),
preserving the original backup. `--reset` restores that backup and deletes it
only after restoration succeeds; use the same `--service` for both commands.
If DNS was automatic, reset clears the manual DNS list.

The public resolver options replace the service's manual DNS list with IPv4
servers. `--automatic` also takes a backup but clears the list instead of
restoring previous custom settings. VPNs or other DNS configuration can
override the selected service's resolver, and these settings don't enable
encrypted DNS.

### Make targets

```bash
make help       # list targets
make aws-env    # generate AWS environment
make cheat      # cheat sheet
make asciinema  # asciinema help
make agg        # agg (asciinema GIF generator) help
make whoami     # show current user
```

## Validation, tests and troubleshooting

```bash
./validate-dotfiles.sh                 # check symlinks, profiles, permissions
bash tests/test-zsh-startup.sh         # zsh starts cleanly
bash tests/test-strap-integration.sh   # Strap adapters (dry-run)
bash tests/test-osx-dns.sh             # dns function
```

`validate-dotfiles.sh` also runs in GitHub Actions on pushes and pull requests
to `main`.

Common fixes:

- **Preview before changing anything:** run any setup script with `--dry-run`
- **A symlink was replaced by a plain file:** re-run `bash setup.sh`
- **A file you edited in `$HOME` was overwritten:** `bootstrap.sh` rsyncs
  repository copies over `$HOME`. Restore from `~/.dotfiles.backup` and make
  the edit in the repository instead.
- **Agent configs missing:** `bash deploy-agents.sh --verbose`

More in [docs/DEPLOYMENT_REFERENCE.md](./docs/DEPLOYMENT_REFERENCE.md).

## Documentation

| Document | Covers |
|----------|--------|
| [llms.txt](./llms.txt) | Run order and rules for AI coding agents |
| [diagrams/README.md](./docs/diagrams/README.md) | Visual bootstrap order: scripts, functions and shell load sequence |
| [DEPLOYMENT.md](./docs/DEPLOYMENT.md) | End-to-end deployment workflow |
| [DEPLOYMENT_WORKFLOW.md](./docs/DEPLOYMENT_WORKFLOW.md) | "Which script should I run?" decision guide |
| [DEPLOYMENT_MATRIX.md](./docs/DEPLOYMENT_MATRIX.md) | Which script deploys each file |
| [DEPLOYMENT_REFERENCE.md](./docs/DEPLOYMENT_REFERENCE.md) | Dry-run, idempotency, troubleshooting |
| [SHELL_CONFIGURATION.md](./docs/SHELL_CONFIGURATION.md) | Shell load sequence |
| [PROFILE_GUIDE.md](./docs/PROFILE_GUIDE.md) | Writing and managing profiles |
| [LANGUAGE_ECOSYSTEM.md](./docs/LANGUAGE_ECOSYSTEM.md) | Language toolchain profiles |
| [PACKAGE_MANAGER_GUIDE.md](./docs/PACKAGE_MANAGER_GUIDE.md) | Homebrew and other package managers |
| [MIGRATION.md](./docs/MIGRATION.md) | Migrating from the old bootstrap-only setup |
| [CHANGELOG.md](./CHANGELOG.md) | Release history |

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md) for guidelines and POSIX-compatible
shell patterns. Changes are planned with OpenSpec; see [AGENTS.md](./AGENTS.md).

## License

[MIT](./LICENSE-MIT.txt) © Adam Buxton

## Acknowledgements

Originally forked from [mathiasbynens/dotfiles](https://github.com/mathiasbynens/dotfiles).
`.macos` started from his [`~/.macos`](https://mths.be/macos) and has since been
audited and adapted for current macOS releases.
