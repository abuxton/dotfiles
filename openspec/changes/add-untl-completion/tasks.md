# Tasks

## 1. Completion

- [x] 1.1 Generate `.zsh.d/_untl` with `untl completion zsh`
- [x] 1.2 Write `.untl_profile` (guard, cache fallback for zsh/bash, `untl_completion_refresh`)
- [x] 1.3 Add `untl` to the optional profile lists in `.zshrc` and `.bash_profile`

## 2. Tests

- [x] 2.1 `tests/test-untl-completion.sh`: stub `untl`, check zsh binding via fpath and via fallback, bash `complete -p`, absent-binary silence, cache regeneration

## 3. Documentation

- [x] 3.1 `docs/PROFILE_GUIDE.md` and `docs/DEPLOYMENT_MATRIX.md` entries
- [x] 3.2 CHANGELOG `[Unreleased]` entry

## 4. Verify

- [x] 4.1 Run the new test, `tests/test-zsh-startup.sh`, `bash -n`/`zsh -n` on changed files, `openspec validate add-untl-completion`
- [x] 4.2 Real check: `untl <TAB>` candidates via `untl __complete ""` and zsh binding in an interactive shell
