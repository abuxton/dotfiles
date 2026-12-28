# Design: Obsidian vaults per machine

- **Public and private split.** The machine files are public, so they hold
  only `DOTFILES_OBSIDIAN_MEMORY` (the `memory` vault, already public in the
  docs) and `DOTFILES_OBSIDIAN_REPOS` (public repos). The private list,
  `~/.config/dotfiles/obsidian`, has `sync NAME` and `repo OWNER/REPO` lines.
  A private doc vault repo goes there too, until it is made public.
- **One reader.** `dotfiles_obsidian_vaults` in `machines/load.sh` prints
  `kind name path`, so setup, validate and the shell agree. Names are checked
  (no `/`, no leading `.`) so a line can't point outside `~/src/obsidian`.
- **Sync stays manual.** Obsidian Sync has no CLI; setup creates the folder
  and prints the steps.
- **Export once filled.** `.obsidian_profile` (everyday profile, after the
  machine settings) replaces the unconditional `.exports` line, so agents on a
  new Mac don't write memory into an empty, unsynced folder.
- **Clones** use `git@github.com:OWNER/REPO.git` (`DOTFILES_GITHUB_CLONE_BASE`
  for tests). A failed clone warns and setup carries on.
