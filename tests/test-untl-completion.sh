#!/usr/bin/env bash
# Tests for untl completion: .zsh.d/_untl on fpath and the .untl_profile fallback.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-untl.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
fail=0
pass() { echo "✓ $*"; }
bad() { echo "✗ $*" >&2; fail=1; }

# Stub untl: emits the committed scripts so tests do not need Until installed.
mkdir -p "$work/bin" "$work/empty"
cat > "$work/bin/untl" <<STUB
#!/bin/sh
echo "untl \$*" >> "\$HOME/calls"
case "\$1 \$2" in
  "completion zsh") cat "$repo/.zsh.d/_untl" ;;
  "completion bash") echo 'complete -F _untl_bash untl; _untl_bash() { :; }' ;;
esac
STUB
chmod +x "$work/bin/untl"

# Drop fpath dirs that already ship _untl (e.g. the Until app's Homebrew site-functions).
strip='for d in $fpath; do [[ -e $d/_untl ]] && fpath=(${fpath:#$d}); done;'
ci='autoload -U compinit; compinit -D -i;'
iso="$strip $ci"

grep -q '^#compdef untl' "$repo/.zsh.d/_untl" && pass "_untl starts with #compdef untl" || bad "_untl header"

# 1. fpath route: compinit binds untl from .zsh.d/_untl.
out=$(HOME="$work" zsh -f -c "$strip fpath=('$repo/.zsh.d' \$fpath); $ci print -r -- \${_comps[untl]}")
[ "$out" = "_untl" ] && pass "zsh fpath binds untl to _untl" || bad "zsh fpath binding: '$out'"

# 2. Profile fallback in zsh (no _untl on fpath) generates the cache.
out=$(HOME="$work" PATH="$work/bin:$PATH" zsh -f -c "$iso source '$repo/.untl_profile'; print -r -- \${_comps[untl]}")
[ "$out" = "_untl" ] && pass "zsh profile fallback binds untl" || bad "zsh fallback binding: '$out'"
[ -s "$work/.cache/untl/_untl" ] && pass "zsh cache written" || bad "zsh cache missing"

# 3. Cache reused, not regenerated, while newer than the binary.
: > "$work/calls"; touch -t 200001010000 "$work/bin/untl"
HOME="$work" PATH="$work/bin:$PATH" zsh -f -c "$iso source '$repo/.untl_profile'"
[ ! -s "$work/calls" ] && pass "cache reused when fresh" || bad "cache regenerated unnecessarily"

# 4. Cache regenerated when the binary is newer.
touch -t 209901010000 "$work/bin/untl"
HOME="$work" PATH="$work/bin:$PATH" zsh -f -c "$iso source '$repo/.untl_profile'"
grep -q 'completion zsh' "$work/calls" && pass "cache regenerated after upgrade" || bad "stale cache not regenerated"

# 5. Already bound via fpath: profile does not run untl.
: > "$work/calls"
HOME="$work" PATH="$work/bin:$PATH" zsh -f -c "$strip fpath=('$repo/.zsh.d' \$fpath); $ci source '$repo/.untl_profile'"
[ ! -s "$work/calls" ] && pass "profile skips when _untl already bound" || bad "profile ran untl despite fpath binding"

# 6. Bash.
out=$(HOME="$work" PATH="$work/bin:$PATH" bash --norc --noprofile -c "source '$repo/.untl_profile'; complete -p untl")
case "$out" in *"-F "*untl) pass "bash completion registered" ;; *) bad "bash: '$out'" ;; esac

# 7. untl absent: silent, no cache.
home2="$work/home2"; mkdir -p "$home2"
out=$(HOME="$home2" PATH="$work/empty:/usr/bin:/bin" zsh -f -c "$iso source '$repo/.untl_profile'; echo rc=\$?" 2>&1)
[ "$out" = "rc=0" ] && pass "zsh silent without untl" || bad "zsh without untl: '$out'"
out=$(HOME="$home2" PATH="$work/empty:/usr/bin:/bin" bash --norc --noprofile -c "source '$repo/.untl_profile'; echo rc=\$?" 2>&1)
[ "$out" = "rc=0" ] && pass "bash silent without untl" || bad "bash without untl: '$out'"
[ ! -e "$home2/.cache" ] && pass "no cache created without untl" || bad "cache created without untl"

# 8. Refresh command writes the checkout copy and ~/.zsh.d.
fake_repo="$work/dotfiles"; mkdir -p "$fake_repo/.zsh.d"
out=$(HOME="$work" DOTFILES_DIR="$fake_repo" PATH="$work/bin:$PATH" zsh -f -c "$iso source '$repo/.untl_profile'; untl_completion_refresh")
cmp -s "$fake_repo/.zsh.d/_untl" "$repo/.zsh.d/_untl" && cmp -s "$work/.zsh.d/_untl" "$repo/.zsh.d/_untl" \
  && [ ! -e "$work/.cache/untl" ] && pass "untl_completion_refresh updates files and clears cache" || bad "refresh: $out"

exit $fail
