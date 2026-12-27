# Design

- **Why shell files:** loaded on every shell start, so no `yq`/`jq` and no
  parsing; `machines/<name>.sh` just sets two variables. `default.sh` is
  loaded first; a machine file adds to it
  (`DOTFILES_SKIP="$DOTFILES_SKIP bob"`).
- **Why a named machine:** hostnames on macOS change (network conflicts add
  `-2`, renames in Settings). This Mac has three different names. The machine
  name is written once and never changes by itself; `machines/hosts` is only
  the fallback.
- **Where it is read from:** `machines/` is read from the repo
  (`$DOTFILES_DIR`, default `~/.dotfiles`), not copied into `$HOME`.
  bootstrap's rsync already skips `*.sh`. `.zshrc` and `.bash_profile` are
  symlinks into the repo, so they already depend on it. If `load.sh` is
  missing, a warning is printed and no profiles load, so it is noticed.
- **Loop stays at top level:** `dotfiles_profiles` prints paths and the rc
  file sources them in its own loop. Sourcing inside a function would make a
  profile's `typeset`/`local` variables function-local in zsh.
- **One list:** the zsh order is used for both shells. `python`, `node` and
  `perl` are marked zsh-only because bash does not load them today, so
  behaviour is unchanged. bash still hides profile stderr, as before.
- **Skip applies to every profile** in both shells (zsh only checked the
  optional ones).
- **zsh pattern matching:** `machines/hosts` patterns are globs; zsh needs
  `globsubst` for a pattern held in a variable, set locally in the function.
- **Git include last** so a machine can override `user.*` and `github.user`.
  git ignores a missing include, so a machine with no gitconfig is fine.
  Credential helper lines move as a block, so the effective helper list is
  unchanged on this Mac.
- **Opt-in by tag (from the grilling session, 2026-12-27):** `default` is
  minimal and machines opt in. A tag named after a profile loads it, so there
  is one idea for opting in (tags) and one list for opting out
  (`DOTFILES_SKIP`, for everyday profiles). Tags may grow; `machines/tags`
  lists each with what it does, and `dotfiles_unknown_tags` catches typos
  outside shell start-up.
- **Per-machine values:** machine files may set a few `DOTFILES_*` values,
  such as `DOTFILES_AWS_PROFILE` (`lv426` on home). Not `AWS_DEFAULT_PROFILE`,
  which the AWS CLI reads itself.
- **Removed:** hashiqube (unused), the `tfx` install at shell start (now from
  Homebrew), `hashicorp_ipv6_disable` (general `ipv6` in `.osx`).
