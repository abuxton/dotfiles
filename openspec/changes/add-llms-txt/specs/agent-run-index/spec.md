# Spec Delta

## Purpose

Give coding agents one short, link-based index that explains how to run, preview and validate this dotfiles deployment safely.

## ADDED Requirements

### Requirement: Root llms.txt index
The repository SHALL provide `llms.txt` at its root in the llms.txt format: one H1 title, a blockquote summary, and H2 sections whose list items are Markdown links with short descriptions.

#### Scenario: Agent given the repository URL
- **WHEN** an agent fetches `llms.txt` from the repository
- **THEN** it finds the run order for the deployment scripts, the preview flags, and links to the scripts and documentation it needs

### Requirement: Safe run guidance
`llms.txt` SHALL tell agents to preview with `--dry-run` before running a script, SHALL identify steps that need a person (sudo, Touch ID, interactive prompts, secrets), and SHALL tell agents not to read or print secrets.

#### Scenario: Agent reaches a privileged step
- **WHEN** a step needs sudo or an interactive prompt
- **THEN** the index tells the agent to hand that step to the person instead of running it unattended

### Requirement: Not deployed to home directory
`bootstrap.sh` SHALL NOT copy `llms.txt` into `$HOME`.

#### Scenario: Bootstrap rsync
- **WHEN** `bootstrap.sh` deploys files with rsync
- **THEN** `llms.txt` is excluded

### Requirement: Self-contained repository references
`llms.txt` SHALL reference only this repository and public upstream projects it already documents, and SHALL NOT reference private resources.

#### Scenario: Reviewing links
- **WHEN** a reviewer checks every link in `llms.txt`
- **THEN** each one resolves to this repository or a public upstream project named in the README
