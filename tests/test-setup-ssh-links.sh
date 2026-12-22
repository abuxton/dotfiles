#!/usr/bin/env bash
# Tests for link_ssh_dir in setup.sh: ~/.ssh must be a local directory whose
# entries link into the synced source, never a symlink to the source itself.
# shellcheck disable=SC2034,SC2088  # variables and "~/.ssh" labels are used inside check's eval strings
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-sshlinks.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
fail=0
pass() { echo "✓ $*"; }
bad() { echo "✗ $*" >&2; fail=1; }
check() { if eval "$2"; then pass "$1"; else bad "$1"; fi; }

# Synced source, as in Dropbox/profile/dotfiles/ssh
src="$work/Dropbox/ssh"
mkdir -p "$src/agent"
: > "$src/agent/s.stale.sock"
echo "Host *" > "$src/config"
echo key > "$src/id_test"; echo pub > "$src/id_test.pub"
echo "github.com ssh-ed25519 AAAA" > "$src/known_hosts"
echo x > "$src/name with space"
: > "$src/.DS_Store"
chmod 600 "$src"/config "$src"/id_test* "$src"/known_hosts "$src/name with space"
snapshot() { (cd "$src" && find . -print0 | sort -z | xargs -0 stat -f '%N %p %z') ; }
before=$(snapshot)

run() { # $1 = dry-run flag (true/false); runs link_ssh_dir in a fresh shell
  HOME="$work/home" SETUP_SH_NO_MAIN=1 bash -c '
    set -eu
    . "$1/setup.sh"
    DRY_RUN=$2
    link_ssh_dir "$3"' _ "$repo" "$1" "$src" 2>&1
}

mkdir -p "$work/home"
ssh="$work/home/.ssh"

# --- 1. ~/.ssh is a symlink to the source (the old deployment) ---
ln -s "$src" "$ssh"
out=$(run true)
check "dry run leaves the directory symlink in place" '[ -L "$ssh" ]'
check "dry run reports what it would link" 'grep -q "Would link: .*/config" <<<"$out"'
check "dry run does not offer to link agent/" '! grep -q "agent" <<<"$out"'

run false >/dev/null
check "~/.ssh is now a real directory" '[ -d "$ssh" ] && ! [ -L "$ssh" ]'
check "~/.ssh is mode 700" '[ "$(stat -f %Lp "$ssh")" = 700 ]'
for f in config id_test id_test.pub known_hosts "name with space"; do
  check "$f links into the source" '[ -L "$ssh/$f" ] && [ "$(readlink "$ssh/$f")" = "$src/$f" ]'
done
check "agent/ is not linked" '! [ -e "$ssh/agent" ] && ! [ -L "$ssh/agent" ]'
check ".DS_Store is not linked" '! [ -e "$ssh/.DS_Store" ]'
check "the source is untouched" '[ "$(snapshot)" = "$before" ]'

# --- 2. idempotent re-run ---
out=$(run false)
check "re-run reports links as already correct" 'grep -q "Symlink already correct: config" <<<"$out"'
check "re-run backs nothing up" '! grep -q "Backed up" <<<"$out"'

# --- 3. a file created locally in ~/.ssh stays local ---
echo local > "$ssh/local_only"
run false >/dev/null
check "local-only file is kept" '[ -f "$ssh/local_only" ] && ! [ -L "$ssh/local_only" ]'

# --- 4. existing real ~/.ssh with a conflicting real file is backed up ---
rm -rf "$ssh" "$work/home/.dotfiles.backup"
mkdir -m 700 "$ssh"; echo old > "$ssh/config"
run false >/dev/null
check "conflicting config replaced by a link" '[ -L "$ssh/config" ]'
check "conflicting config backed up" 'ls "$work/home/.dotfiles.backup"/config.backup.* >/dev/null 2>&1'

# --- 5. a new entry in the source is picked up on re-run ---
echo new > "$src/id_new"
run false >/dev/null
check "new source entry linked on re-run" '[ -L "$ssh/id_new" ]'

# --- 6. setup.sh still runs main when sourced without SETUP_SH_NO_MAIN ---
out=$(HOME="$work/home" bash -c '. "$1/setup.sh" --help' _ "$repo" 2>&1)
check "sourcing setup.sh still runs main" 'grep -q "^USAGE:" <<<"$out"'

exit $fail
