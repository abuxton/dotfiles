# Proposal

## Why

The macOS Application Firewall is off on this Mac, and checking or changing it
means going to System Settings > Network > Firewall. A shell command is
quicker, works over SSH, and can be used in scripts.

## What Changes

- Add a `firewall` function to `.osx`, in the style of `wifi` and `dns`:
  - `firewall` / `firewall status`: show whether the firewall is on, plus
    block-all, stealth mode and the allow-signed-software settings. Returns 0
    when on, 1 when off, so scripts can test it.
  - `firewall on` / `firewall off`: switch it (needs sudo), then read the state
    back and fail if it did not change.
  - `firewall stealth on|off` and `firewall blockall on|off`.
  - `firewall apps`: list per-app rules.
  - `firewall help`.
- Add `tests/test-osx-firewall.sh` (mocked `socketfilterfw`, bash and zsh).
- CHANGELOG entry.

## Capabilities

### New Capabilities
- `macos-firewall`: check and switch the macOS Application Firewall from the shell.

### Modified Capabilities

## Impact

`.osx` only; it is already sourced by `.zshrc` and `.bash_profile`. Nothing
runs at shell start-up. Non-goals: `pf` packet-filter rules and adding or
blocking individual apps.
