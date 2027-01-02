# Proposal: Grok Build on home, mdbai on work2

## Why
The new work Mac (work2) is for MongoDB work and should get mdbai, the
offline MongoDB assistant (`abuxton/mdbai`). The home Mac should get xAI's
Grok Build CLI (`grok`). Neither is set up by the dotfiles today: both were
installed by hand on this Mac, and a fresh Mac gets neither.

## What changes
- New tag `grok` (agents): loads `.grok_profile`, which puts `~/.grok/bin` on
  PATH and caches shell completion. Only `home` has it.
- New tag `mdbai` (installed tools): no profile. Only `work2` has it.
- `setup.sh` installs a tagged tool that is missing: mdbai from the
  `abuxton/mdbai` Homebrew tap, grok with xAI's installer. It then prints the
  next steps (`mdbai setup`, `grok login`).

## Who benefits
The owner, setting up work2 and rebuilding home without remembering how each
tool was installed.
