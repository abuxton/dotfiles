## ADDED Requirements

### Requirement: Show firewall status
`.osx` SHALL define `firewall`, usable in bash and zsh. With no arguments or
`status` it SHALL print the global state, block-all, stealth mode and
allow-signed settings without needing sudo.

#### Scenario: Firewall on
- **WHEN** the firewall is enabled
- **THEN** a `✓` line says it is on and the command returns 0

#### Scenario: Firewall off
- **WHEN** the firewall is disabled
- **THEN** a `✗` line says it is off, with the command to turn it on, and the command returns 1

#### Scenario: Tool missing
- **WHEN** `socketfilterfw` is not present (not macOS)
- **THEN** an error is printed to stderr and the command returns 2

### Requirement: Switch the firewall
`firewall on|off`, `firewall stealth on|off` and `firewall blockall on|off`
SHALL apply the setting with sudo, then read it back.

#### Scenario: Change applied
- **WHEN** the setting changes as asked
- **THEN** the new status is printed and the command returns 0

#### Scenario: Change refused
- **WHEN** sudo or `socketfilterfw` fails, or the read-back does not match (for example a setting managed by MDM)
- **THEN** an error is printed to stderr and the command returns 1

### Requirement: Reject bad input
Unknown subcommands or values SHALL print an error and return 2 without
calling sudo.

#### Scenario: Unknown subcommand
- **WHEN** `firewall bogus` or `firewall stealth maybe` is run
- **THEN** a `firewall:` error is printed and nothing is changed
