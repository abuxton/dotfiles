#!/usr/bin/env bash
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)

if [ "${1:-}" != "--run" ]; then
  for shell in /bin/bash /bin/zsh; do
    "$shell" "$0" --run
  done
  echo 'macOS IPv6 tests passed'
  exit
fi

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-ipv6.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
log="$test_dir/sudo-calls"
output="$test_dir/output"
state_dir="$test_dir/state"
mkdir -p "$state_dir"
for svc in Wi-Fi 'USB LAN' Bridge; do printf 'Automatic\n' > "$state_dir/$svc"; done
list_fail=0 sudo_fail=0 frozen=0

# Mock networksetup: per-service IPv6 state in $state_dir/<service>
networksetup() {
  case "$1" in
    -listallnetworkservices)
      [ "$list_fail" -eq 0 ] || return 1
      printf '%s\n' 'An asterisk (*) denotes that a network service is disabled.' Wi-Fi 'USB LAN' '*Bridge' ;;
    -getinfo)
      [ -f "$state_dir/$2" ] || return 4
      printf 'Manual Configuration\nIP address: 192.0.2.1\nIPv6: %s\n' "$(cat "$state_dir/$2")" ;;
    -setv6off) [ "$frozen" -eq 1 ] || printf 'Off\n' > "$state_dir/$2" ;;
    -setv6automatic) [ "$frozen" -eq 1 ] || printf 'Automatic\n' > "$state_dir/$2" ;;
    *) return 64 ;;
  esac
}
sudo() {
  printf '%s\n' "$*" >> "$log"
  [ "$sudo_fail" -eq 0 ] || return 1
  "$@"
}

. "$repo/.osx"

fail() { echo "FAIL ($0): $*" >&2; exit 1; }

# Status: every service, disabled ones too (the * is stripped), no sudo
: > "$log"
ipv6 > "$output" 2>&1 || fail 'status failed'
for svc in Wi-Fi 'USB LAN' Bridge; do
  grep -q "^$svc: *Automatic$" "$output" || fail "status missing $svc"
done
[ "$(wc -l < "$output" | tr -d ' ')" -eq 3 ] || fail 'status printed the header line'
[ ! -s "$log" ] || fail 'status called sudo'
ipv6 status > "$test_dir/again" 2>&1
cmp -s "$output" "$test_dir/again" || fail 'ipv6 and ipv6 status differ'

# Off for one service, then for all
ipv6 off --service Wi-Fi > "$output" 2>&1 || fail 'off --service failed'
grep -qx 'networksetup -setv6off Wi-Fi' "$log" || fail 'off did not call sudo networksetup'
grep -q '^Wi-Fi: *Off$' "$output" || fail 'Wi-Fi not off'
[ "$(cat "$state_dir/USB LAN")" = Automatic ] || fail '--service changed another service'
ipv6 --service Wi-Fi | grep -q 'Off$' || fail 'status --service'
ipv6 off > /dev/null 2>&1 || fail 'off for all failed'
for svc in Wi-Fi 'USB LAN' Bridge; do [ "$(cat "$state_dir/$svc")" = Off ] || fail "$svc not off"; done

# On means Automatic
ipv6 on > "$output" 2>&1 || fail 'on failed'
for svc in Wi-Fi 'USB LAN' Bridge; do [ "$(cat "$state_dir/$svc")" = Automatic ] || fail "$svc not automatic"; done

# Failures: sudo refused, change ignored, unknown service, list fails
sudo_fail=1
if ipv6 off --service Wi-Fi > "$output" 2>&1; then fail 'off succeeded when sudo failed'; fi
grep -q '^ipv6: failed to turn IPv6 off on Wi-Fi' "$output" || fail 'sudo failure message'
sudo_fail=0
frozen=1
if ipv6 off --service Wi-Fi > "$output" 2>&1; then fail 'off succeeded when the change was ignored'; fi
grep -q 'Wi-Fi is Automatic, not Off' "$output" || fail 'ignored change message'
frozen=0
if ipv6 --service Nope > "$output" 2>&1; then fail 'status accepted an unknown service'; fi
grep -q 'could not read Nope' "$output" || fail 'unknown service message'
list_fail=1
if ipv6 > "$output" 2>&1; then fail 'status succeeded when listing failed'; fi
list_fail=0

# Bad input: returns 2, no sudo
for args in 'bogus' 'off --service' 'on --nope' 'status extra'; do
  : > "$log"
  rc=0
  eval "set -- $args"   # split the argument string (zsh does not word-split)
  ipv6 "$@" > "$output" 2>&1 || rc=$?
  [ "$rc" -eq 2 ] || fail "expected 2 for: ipv6 $args (got $rc)"
  [ ! -s "$log" ] || fail "sudo called for: ipv6 $args"
done

ipv6 help | grep -q '^Usage: ipv6' || fail 'help'
