## ADDED Requirements

### Requirement: Vault list per machine
`dotfiles_obsidian_vaults` SHALL list the memory vault and public repos from the machine file, and private vaults from `~/.config/dotfiles/obsidian`.

#### Scenario: Machines
- **WHEN** the machine is `home`, `work` or `work2`
- **THEN** the memory vault `~/src/obsidian/memory` is listed; `work` also lists `abuxton/obsidian-vault-hashicorp`; `default` lists none from the repo

#### Scenario: Bad local line
- **WHEN** the private list has a name with `/`, `..` or an unknown kind
- **THEN** the line is ignored with a warning

### Requirement: No private vault names in the repo
Machine files SHALL name only the memory vault and public vault repos.

#### Scenario: Test
- **WHEN** a machine file sets another vault name
- **THEN** `tests/test-machine-profiles.sh` fails

### Requirement: Memory only when filled
`OBSIDIAN_VAULT_PATH` SHALL be exported only when the memory vault contains notes.

#### Scenario: New Mac
- **WHEN** `~/src/obsidian/memory` is empty
- **THEN** `OBSIDIAN_VAULT_PATH` is unset and `validate-dotfiles.sh` warns to connect it with Obsidian Sync

### Requirement: Setup builds the vaults
`setup.sh` SHALL create Sync vault folders, clone missing repo vaults, create the private list (mode 600) if missing, and be safe to re-run.

#### Scenario: Existing folder that is not a clone
- **WHEN** a repo vault's folder exists and is not a git clone
- **THEN** setup leaves it alone and warns
