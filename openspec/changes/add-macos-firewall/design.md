# Design

- **Tool:** `/usr/libexec/ApplicationFirewall/socketfilterfw`. It reads state
  without sudo and sets it with sudo. Writing `com.apple.alf` with `defaults`
  no longer works on recent macOS, so it is not used. The path can be
  overridden with `SOCKETFILTERFW`, which the test uses for a mock.
- **Parsing:** `--getglobalstate` prints `(State = N)`; 0 is off, 1 on, 2 the
  old "essential services only" mode, which is reported as on with block-all.
  The other getters print `enabled`/`disabled`, `on`/`off` or
  `ENABLED`/`DISABLED`; one helper turns these into on/off.
- **Read-back:** after a set, the state is read again. A managed Mac can
  refuse changes while `socketfilterfw` still exits 0, so the read-back is the
  real check.
- **sudo:** called as `\sudo`, as `dns` does, to skip any alias.
- **Exit codes:** status returns 0 on, 1 off, 2 check failed; set commands
  return 0 applied, 1 failed, 2 bad usage.
- **Placement:** `.osx` holds the other macOS helpers (`wifi`, `dns`).
