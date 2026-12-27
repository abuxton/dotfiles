# Proposal

## Why

The dotfiles are about to run on a second Mac, a new work machine. Today the
only per-machine rule is a hostname `case` copied into `.zshrc` and
`.bash_profile`, which skips the `bob` profile on this Mac. It can only skip
whole optional profiles, the hostname it relies on can change, and a lot of
the config assumes this Mac: secrets read from Dropbox without checking they
exist, `/Users/abuxton` paths, and machine-only git settings (Vault Radar
hooks, Git Credential Manager).

## What Changes

- New `machines/` folder:
  - `load.sh`: works out the machine name and loads its settings; provides
    `dotfiles_profiles` (the one ordered list of profiles for this shell),
    `dotfiles_has <tag>` and `dotfiles_machine`.
  - `default.sh`, `home.sh`, `work.sh`: `DOTFILES_SKIP` (profiles not loaded)
    and `DOTFILES_TAGS` (parts of profiles that are turned on).
  - `hosts`: hostname patterns mapped to machine names, used until a machine
    is named.
  - `home.gitconfig`, `work.gitconfig`: machine-only git settings and identity.
- The machine name comes from `$DOTFILES_MACHINE`, then
  `~/.config/dotfiles/machine` (written by `setup.sh --machine NAME`), then
  `machines/hosts`, then `default`.
- `.zshrc` and `.bash_profile` load profiles from `dotfiles_profiles` and drop
  their own lists and hostname rules. zsh drops the `nomad` oh-my-zsh plugin
  unless the machine has the `nomad` tag.
- `.hashicorp_profile`, `.github_profile`, `.python_profile` and `.zshrc`
  plugins: work-only and personal parts load only with their tags.
- Secret files from Dropbox are read only when they exist.
- `/Users/abuxton` paths become `$HOME` or `~`; `GITHUB_USER` comes from
  `git config github.user`.
- `.gitconfig` includes `~/.config/dotfiles/machine.gitconfig`; `setup.sh`
  links it to `machines/<name>.gitconfig`. Vault Radar hooks and Git
  Credential Manager move into `home.gitconfig`.
- `brewfile-setup.sh` uses `Brewfile.<machine>` when it exists.
- `validate-dotfiles.sh` reports the machine and what it skips.
- Opt-in by tag: everyday profiles load everywhere; `bob`, `instruqt`,
  `openai`, `atlasssian`, `perl` and `rust` load only with a tag of the same
  name; other tags (`consul`, `nomad`, `vault-ent`, `ghe`, `hashicorp-work`,
  `octoprint`, `mongodb`) turn on parts of profiles and plugins. Every tag is
  listed in `machines/tags`.
- Machines: `home` (this Mac: `openai`, `octoprint`, AWS default `lv426`, no
  Vault Radar), `work` (current work Mac `abuxton-VC9K654WF7`: Bob, Instruqt,
  Jira, Consul, Nomad, Vault Enterprise, GitHub Enterprise, HashiCorp work
  tools, Vault Radar), `work2` (new work Mac: MongoDB plugins), `default`.
- `.hashicorp_profile`: hashiqube, `hashicorp_health`, the `tfx` install and
  `hashicorp_ipv6_disable` are removed; `ipv6 [status|on|off]` in `.osx`
  replaces the last.
- `.aws_profile`: `DOTFILES_AWS_PROFILE` (per machine) replaces
  `AWS_WORK_PROFILE`.

## Capabilities

### New Capabilities
- `machine-profiles`: choose per machine which profiles and profile parts load.

## Impact

`.zshrc`, `.bash_profile`, `.gitconfig`, several `.*_profile` files,
`setup.sh`, `brewfile-setup.sh`, `validate-dotfiles.sh`, new `machines/`.
Nothing new is copied into `$HOME`: `machines/` is read from the repo
(`$DOTFILES_DIR`, default `~/.dotfiles`).
