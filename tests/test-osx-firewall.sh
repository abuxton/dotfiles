#!/usr/bin/env bash
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)

if [ "${1:-}" != "--run" ]; then
  for shell in /bin/bash /bin/zsh; do
    "$shell" "$0" --run
  done
  echo 'macOS firewall tests passed'
  exit
fi

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-firewall.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
state="$test_dir/state"
log="$test_dir/sudo-calls"
output="$test_dir/output"
mkdir -p "$state"

# Mock socketfilterfw: settings live in $state/<name>; "frozen" ignores sets (MDM).
SOCKETFILTERFW="$test_dir/socketfilterfw"
export SOCKETFILTERFW
cat > "$SOCKETFILTERFW" <<EOF
#!/bin/sh
s="$state"
get() { cat "\$s/\$1" 2>/dev/null || echo off; }
case "\$1" in
  --getglobalstate)
    case "\$(get global)" in
      on) echo 'Firewall is enabled. (State = 1)' ;;
      essential) echo 'Firewall is blocking all non-essential connections. (State = 2)' ;;
      *) echo 'Firewall is disabled. (State = 0)' ;;
    esac ;;
  --getblockall)
    if [ "\$(get blockall)" = on ]; then echo 'Firewall has block all state set to enabled.'
    else echo 'Firewall has block all state set to disabled.'; fi ;;
  --getstealthmode) echo "Firewall stealth mode is \$(get stealth)" ;;
  --getallowsigned)
    echo 'Automatically allow built-in signed software ENABLED.'
    echo 'Automatically allow downloaded signed software DISABLED.' ;;
  --listapps) echo 'Total number of apps = 0' ;;
  --setglobalstate) [ -e "\$s/frozen" ] || echo "\$2" > "\$s/global" ;;
  --setblockall) [ -e "\$s/frozen" ] || echo "\$2" > "\$s/blockall" ;;
  --setstealthmode) [ -e "\$s/frozen" ] || echo "\$2" > "\$s/stealth" ;;
  *) echo "usage: socketfilterfw" >&2; exit 64 ;;
esac
EOF
chmod +x "$SOCKETFILTERFW"

sudo_fail=0
sudo() {
  printf '%s\n' "$*" >> "$log"
  [ "$sudo_fail" -eq 0 ] || return 1
  "$@"
}

. "$repo/.osx"

fail() { echo "FAIL: $*" >&2; exit 1; }

# Status when off: returns 1, says how to turn it on, no sudo
: > "$log"
if firewall > "$output" 2>&1; then fail 'status returned 0 while off'; fi
grep -q '^✗ Firewall: off (turn on: firewall on)' "$output" || fail 'off status line'
grep -q 'Stealth mode: off' "$output" || fail 'stealth line'
grep -q 'Allow built-in signed software: on' "$output" || fail 'built-in signed line'
grep -q 'Allow downloaded signed software: off' "$output" || fail 'downloaded signed line'
firewall status > "$test_dir/status2" 2>&1 || true
diff "$output" "$test_dir/status2" || fail 'firewall and firewall status differ'
[ ! -s "$log" ] || fail 'status called sudo'

# Turn on: uses sudo, reads back, prints status, returns 0
firewall on > "$output" 2>&1 || fail 'firewall on failed'
grep -qx "$SOCKETFILTERFW --setglobalstate on" "$log" || fail 'on did not call sudo socketfilterfw'
grep -q '^✓ Firewall: on' "$output" || fail 'on status line'
firewall > /dev/null || fail 'status returned non-zero while on'

# Stealth and block all
firewall stealth on > "$output" 2>&1 || fail 'stealth on failed'
grep -q 'Stealth mode: on' "$output" || fail 'stealth not on'
firewall blockall on > "$output" 2>&1 || fail 'blockall on failed'
grep -q 'Block all incoming: on' "$output" || fail 'blockall not on'
firewall blockall off > /dev/null 2>&1 || fail 'blockall off failed'
firewall stealth off > /dev/null 2>&1 || fail 'stealth off failed'

# Legacy State = 2 reports on with block all
echo essential > "$state/global"
firewall > "$output" 2>&1 || fail 'State 2 not reported as on'
grep -q 'Block all incoming: on' "$output" || fail 'State 2 not reported as block all'
echo on > "$state/global"

# Turn off
firewall off > "$output" 2>&1 || fail 'firewall off failed'
grep -q '^✗ Firewall: off' "$output" || fail 'off after firewall off'

# sudo fails: returns 1, state unchanged
sudo_fail=1
if firewall on > "$output" 2>&1; then fail 'on succeeded when sudo failed'; fi
grep -q '^firewall: failed to turn firewall on' "$output" || fail 'sudo failure message'
sudo_fail=0

# Setting refused (MDM): socketfilterfw exits 0 but nothing changes
touch "$state/frozen"
if firewall on > "$output" 2>&1; then fail 'on succeeded when the change was refused'; fi
grep -q 'firewall is still off' "$output" || fail 'refused change message'
if firewall stealth on > "$output" 2>&1; then fail 'stealth on succeeded when refused'; fi
grep -q 'stealth mode is still off' "$output" || fail 'refused stealth message'
rm "$state/frozen"

# apps
firewall apps | grep -q 'Total number of apps' || fail 'apps'

# Bad input: returns 2, no sudo
assert_invalid() {
  : > "$log"
  rc=0
  firewall "$@" > "$output" 2>&1 || rc=$?
  [ "$rc" -eq 2 ] || fail "expected 2 for: firewall $* (got $rc)"
  grep -q '^firewall:' "$output" || fail "no error for: firewall $*"
  [ ! -s "$log" ] || fail "sudo called for: firewall $*"
}
assert_invalid bogus
assert_invalid stealth
assert_invalid stealth maybe
assert_invalid blockall on extra
assert_invalid on now
assert_invalid status -a

# Help
firewall help > "$output"
grep -q '^Usage: firewall' "$output" || fail 'help'
for arg in -h --help; do
  firewall "$arg" | diff "$output" - || fail "help differs for $arg"
done

# Tool missing: returns 2
SOCKETFILTERFW="$test_dir/missing"
rc=0
firewall > "$output" 2>&1 || rc=$?
[ "$rc" -eq 2 ] || fail "missing tool returned $rc"
grep -q 'not found (macOS only)' "$output" || fail 'missing tool message'
