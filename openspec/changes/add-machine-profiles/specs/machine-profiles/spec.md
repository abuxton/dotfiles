## ADDED Requirements

### Requirement: Name the machine
`machines/load.sh` SHALL set `DOTFILES_MACHINE_NAME` from, in order,
`$DOTFILES_MACHINE`, the first line of `~/.config/dotfiles/machine`, the first
matching pattern in `machines/hosts`, or `default`.

#### Scenario: Named machine
- **WHEN** `~/.config/dotfiles/machine` contains `work`
- **THEN** `machines/default.sh` and then `machines/work.sh` are loaded

#### Scenario: Hostname fallback
- **WHEN** no machine is named and the short hostname matches a pattern in `machines/hosts`
- **THEN** that line's machine name is used

#### Scenario: Unsafe or unknown name
- **WHEN** the name has characters other than letters, digits, `-` and `_`, or has no `machines/<name>.sh`
- **THEN** a warning is printed and `default` is used

### Requirement: Skip whole profiles
`dotfiles_profiles` SHALL print the profiles to load, in one fixed order, for
the current shell, leaving out any named in `DOTFILES_SKIP` and zsh-only
profiles under bash.

#### Scenario: Opt-in profiles
- **WHEN** a profile in `DOTFILES_OPTIN_PROFILES` (bob, instruqt, openai, atlasssian, perl, rust) has no tag of the same name
- **THEN** it is not listed; with the tag, it is

#### Scenario: Work and home Macs
- **WHEN** the machine is `work`
- **THEN** `.bob_profile`, `.instruqt_profile` and `.atlasssian_profile` are listed and `.openai_profile` is not
- **WHEN** the machine is `home`
- **THEN** `.openai_profile` is listed and the work profiles are not

### Requirement: Switch parts of profiles
`dotfiles_has TAG` SHALL succeed only when TAG is in `DOTFILES_TAGS`.

#### Scenario: Consul and Nomad
- **WHEN** the machine has no `consul` or `nomad` tag
- **THEN** `.hashicorp_profile` sets no Consul paths, aliases or completions, and zsh does not load the `nomad` plugin

### Requirement: Machine git settings
`.gitconfig` SHALL include `~/.config/dotfiles/machine.gitconfig` last, and
`setup.sh` SHALL link it to `machines/<name>.gitconfig` when that exists.

#### Scenario: Vault Radar
- **WHEN** the machine is `work`
- **THEN** `core.hooksPath` is the Vault Radar hooks; on `home` it is unset, so each repo's own hooks run

#### Scenario: Different identity
- **WHEN** a machine gitconfig sets `user.email` or `github.user`
- **THEN** it overrides the shared value

### Requirement: Known tags
Every tag a machine uses SHALL be listed in `machines/tags`.

#### Scenario: Typo
- **WHEN** a machine lists a tag that `machines/tags` does not
- **THEN** `dotfiles_machine` prints a warning naming it, and the test fails

### Requirement: Work on another account
No shell file or `.gitconfig` SHALL hard-code `/Users/abuxton`. A missing
secret file SHALL leave its variable unset without printing an error.

#### Scenario: Different username, no Dropbox
- **WHEN** a shell starts for a user other than `abuxton` with no `~/Dropbox`
- **THEN** paths point under that user's `$HOME` and no `No such file` errors are printed
