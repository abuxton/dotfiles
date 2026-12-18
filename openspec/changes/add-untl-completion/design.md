# Design

## Context

`.zshrc` sets `fpath=(~/.zsh.d/ $fpath)` before `source $ZSH/oh-my-zsh.sh`,
which runs `compinit`. `~/.zsh.d` is an rsync copy made by `bootstrap.sh`;
`.*_profile` files are symlinked by `setup.sh` and sourced after `compinit`.
`untl` is a Cobra CLI: its zsh script is a thin wrapper that calls
`untl __complete` at completion time, so it does not go stale when `untl`
gains commands.

## Goals / Non-Goals

**Goals:**
- `untl <TAB>` completes commands, subcommands and flags in zsh and bash.
- No error and no output at startup when `untl` is absent.
- Startup does not run `untl` on every shell: generate once, reuse the cache.

**Non-Goals:**
- Installing `untl` (it ships with the Until desktop app, not Homebrew).
- Aliases or wrappers for `untl` commands.

## Decisions

- **Commit the generated `_untl` in `.zsh.d/`.** This is the zsh-native route
  and matches `_cht`. Because the script delegates to `untl __complete`, the
  committed copy only needs regenerating if Cobra changes its script format.
- **Profile fallback with a cache.** Until `bootstrap.sh` re-syncs `~/.zsh.d`,
  `_untl` is not on `fpath`. The profile checks `$_comps[untl]`; if unset it
  sources `${XDG_CACHE_HOME:-$HOME/.cache}/untl/_untl`, generated on first use
  and regenerated when the `untl` binary is newer than the cache (`-nt`).
  Bash uses the same cache with `untl.bash`.
- **`untl_completion_refresh`** rewrites `$DOTFILES_DIR/.zsh.d/_untl` (default
  `~/.dotfiles`), copies it to `~/.zsh.d/`, and clears the cache, so a person can
  update the committed copy after a `untl` upgrade.
- **Profile name `untl`** fits the existing `_skip_profiles` per-host opt-out.

## Risks / Trade-offs

- A failed `untl completion` run would leave an empty cache: write to a temp
  file and move it into place only on success.
