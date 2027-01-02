## ADDED Requirements

### Requirement: Tags choose the Macs
`grok` SHALL be tagged on `home` only, and `mdbai` on `work2` only.

#### Scenario: Machines
- **WHEN** the machine is `home`
- **THEN** its tags include `grok` and not `mdbai`, and `.grok_profile` loads
- **WHEN** the machine is `work` or `default`
- **THEN** neither tag is set and `.grok_profile` does not load
- **WHEN** the machine is `work2`
- **THEN** its tags include `mdbai` and not `grok`

### Requirement: Setup installs missing tagged tools
`setup.sh` SHALL install a tagged tool only when it is missing, honour
`--dry-run`, and never run `mdbai setup`.

#### Scenario: Already installed
- **WHEN** `mdbai` or `grok` is already on PATH (or in `~/.grok/bin`)
- **THEN** setup reports it and installs nothing

#### Scenario: Dry run
- **WHEN** setup runs with `--dry-run`
- **THEN** it prints what it would install and runs no installer

#### Scenario: No Homebrew
- **WHEN** `mdbai` is tagged and `brew` is missing
- **THEN** setup warns and carries on

### Requirement: Grok never blocks start-up
`.grok_profile` SHALL build completion with a 5 second limit and cache the
result, like `.codex_profile`.

#### Scenario: Hanging CLI
- **WHEN** `grok completions` hangs
- **THEN** start-up waits at most about 5 seconds once, and does not retry for a day
