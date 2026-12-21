## ADDED Requirements

### Requirement: Report GitHub and GitLab status from the shell
`.github_profile` SHALL define `github_status`, `gitlab_status` and
`git_hosts_status`, usable in bash and zsh.

#### Scenario: All operational
- **WHEN** both services report operational
- **THEN** each prints one `✓` summary line and the command returns 0

#### Scenario: Degraded service
- **WHEN** a service reports a non-operational component or an active incident
- **THEN** the summary, each degraded component and each incident are printed and the command returns 1

#### Scenario: All components
- **WHEN** `-a` is passed
- **THEN** every component is listed, healthy or not

#### Scenario: Check fails
- **WHEN** the endpoint cannot be reached, or `curl`/`jq` is missing
- **THEN** an error is printed to stderr and the command returns 2

### Requirement: No start-up cost
Sourcing `.github_profile` SHALL NOT make network requests for status checks.
