# Proposal: Obsidian vaults per machine

## Why
Agents on every Mac use the agent-memory vault through `OBSIDIAN_VAULT_PATH`,
but nothing created `~/src/obsidian`, and `.exports` set the variable even
where the vault didn't exist. Macs differ: the new work Mac has a work vault
and no personal writing vault. The repo is public, so it can't list private
vault names.

## What changes
- Machine files name the agent-memory vault and public vault repos only.
- Private vaults are listed per Mac in the untracked `~/.config/dotfiles/obsidian`.
- `setup.sh` creates the folders, clones repo vaults, and explains Obsidian Sync.
- `.obsidian_profile` exports `OBSIDIAN_VAULT_PATH` once the vault has notes, and adds `obsidian_vaults`.
- `validate-dotfiles.sh` checks the vaults; agent instructions stop naming private vaults.

## Who benefits
The owner, setting up work2 with the same memory and a work vault, without
publishing private vault names.
