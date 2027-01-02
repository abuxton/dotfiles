#!/usr/bin/env bash
# .codex_profile, .opencode_profile and .grok_profile must never block shell start-up: a CLI
# whose `completion` command hangs gets 5 seconds once, then is not retried
# for a day or until the binary changes. A working one is cached and sourced.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
if [ "${1:-}" != "--run" ]; then
  for shell in /bin/bash /bin/zsh; do "$shell" "$0" --run; done
  echo 'agent completion tests passed'
  exit
fi

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-agent-comp.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
fail() { echo "FAIL ($0, ${ZSH_VERSION:+zsh}${BASH_VERSION:+bash}): $*" >&2; exit 1; }
command -v timeout >/dev/null 2>&1 || command -v gtimeout >/dev/null 2>&1 || { echo "skip: no timeout command"; exit 0; }

bin="$test_dir/bin" calls="$test_dir/calls"
mkdir -p "$bin"
export XDG_CACHE_HOME="$test_dir/cache"
PATH="$bin:$PATH"
[ -n "${ZSH_VERSION:-}" ] && compdef() { :; }  # stands in for compinit
shell=${ZSH_VERSION:+zsh}; shell=${shell:-bash}

# shellcheck disable=SC2016 # $0 and $* are for the fake scripts to expand
fake() { # $1 = name, $2 = hang|ok
  if [ "$2" = hang ]; then
    printf '#!/bin/sh\necho "$0 $*" >> "%s"\nexec sleep 30\n' "$calls" > "$bin/$1"
  else
    printf '#!/bin/sh\necho "$0 $*" >> "%s"\necho "%s_completion_loaded=1"\n' "$calls" "$1" > "$bin/$1"
  fi
  chmod +x "$bin/$1"
}
elapsed() { # runs "$@" and prints whole seconds taken
  local start=$SECONDS; "$@"; echo $(( SECONDS - start ))
}

# Hanging codex: about 5 seconds once, then no call at all
fake codex hang
: > "$calls"
t=$(elapsed . "$repo/.codex_profile")
t=${t##*$'\n'}
[ "$t" -le 8 ] || fail "hanging codex blocked start-up for ${t}s"
[ -e "$XDG_CACHE_HOME/codex-completion.$shell.failed" ] || fail 'failure not recorded'
: > "$calls"
t=$(elapsed . "$repo/.codex_profile"); t=${t##*$'\n'}
[ "$t" -le 1 ] || fail "second start-up took ${t}s"
[ ! -s "$calls" ] || fail "codex retried after a recorded failure: $(cat "$calls")"

# The binary changes and works: rebuilt, cached, sourced, failure cleared
sleep 1; fake codex ok
codex_completion_loaded=0
. "$repo/.codex_profile"
[ "$codex_completion_loaded" = 1 ] || fail 'working codex completion not sourced'
[ -s "$XDG_CACHE_HOME/codex-completion.$shell" ] || fail 'completion not cached'
[ ! -e "$XDG_CACHE_HOME/codex-completion.$shell.failed" ] || fail 'failure marker not cleared'
: > "$calls"; . "$repo/.codex_profile"
[ ! -s "$calls" ] || fail 'cached completion rebuilt without a change'

# An unchanged binary whose failure is over a day old is tried again
days_ago() { date -v-"$1"d +%Y%m%d%H%M 2>/dev/null || date -d "$1 days ago" +%Y%m%d%H%M; }
rm -f "$XDG_CACHE_HOME/codex-completion.$shell"
touch -t "$(days_ago 3)" "$bin/codex"
: > "$XDG_CACHE_HOME/codex-completion.$shell.failed"
: > "$calls"; . "$repo/.codex_profile"
[ ! -s "$calls" ] || fail 'fresh failure on an unchanged codex retried'
touch -t "$(days_ago 2)" "$XDG_CACHE_HOME/codex-completion.$shell.failed"
codex_completion_loaded=0
. "$repo/.codex_profile"
[ "$codex_completion_loaded" = 1 ] || fail 'failure older than a day not retried'
[ ! -e "$XDG_CACHE_HOME/codex-completion.$shell.failed" ] || fail 'expired failure marker not cleared'

# opencode (zsh only) behaves the same
if [ "$shell" = zsh ]; then
  fake opencode hang
  t=$(elapsed . "$repo/.opencode_profile"); t=${t##*$'\n'}
  [ "$t" -le 8 ] || fail "hanging opencode blocked start-up for ${t}s"
  : > "$calls"; . "$repo/.opencode_profile"
  [ ! -s "$calls" ] || fail 'opencode retried after a recorded failure'
fi
# grok behaves the same, and a working one is cached and sourced.
# Its own HOME, so the profile cannot put a real ~/.grok/bin ahead of the fake.
HOME="$test_dir/home"; mkdir -p "$HOME"
fake grok hang
t=$(elapsed . "$repo/.grok_profile"); t=${t##*$'\n'}
[ "$t" -le 8 ] || fail "hanging grok blocked start-up for ${t}s"
: > "$calls"; . "$repo/.grok_profile"
[ ! -s "$calls" ] || fail 'grok retried after a recorded failure'
sleep 1; fake grok ok
grok_completion_loaded=0
. "$repo/.grok_profile"
[ "$grok_completion_loaded" = 1 ] || fail 'working grok completion not sourced'
grep -q "grok completions $shell" "$calls" || fail "grok completion not asked for $shell: $(cat "$calls")"
# With grok only in ~/.grok/bin, the profile puts it on PATH
mkdir -p "$HOME/.grok/bin"; mv "$bin/grok" "$HOME/.grok/bin/grok"
( . "$repo/.grok_profile"; [ "$(command -v grok)" = "$HOME/.grok/bin/grok" ] ) || fail "\$HOME/.grok/bin not added to PATH"
pkill -f "$test_dir/bin" 2>/dev/null || true
