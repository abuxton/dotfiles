#!/usr/bin/env bash
# deploy-agents.sh deploys only the agents a machine's tags turn on, and lays
# agents/claude-profiles/<profile>/ over agents/.claude. Dry runs only.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-deploy-agents.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
fail() { echo "FAIL ($0): $*" >&2; exit 1; }

plan() { # $1 = machine; prints the dry-run plan with $HOME and the repo shortened
  env -i HOME="$test_dir/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" \
    DOTFILES_MACHINE="$1" bash "$repo/deploy-agents.sh" --dry-run --skip-skills < /dev/null 2>&1 \
    | sed 's/\x1b\[[0-9;]*m//g' | sed "s|$test_dir/home|~|g; s|$repo|REPO|g"
}
mkdir -p "$test_dir/home"

home=$(plan home)
work=$(plan work)
default=$(plan default)

has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
for p in "~/.claude/CLAUDE.md ← REPO/agents/.claude/CLAUDE.md" "~/.github ← REPO/agents/.github" 'plugins/{claude,codex,gemini}/'; do
  has "$home" "$p" || fail "home plan lacks: $p"
done
has "$work" 'plugins/{claude}/' || fail 'work should get only the claude plugin'
has "$work" 'not deployed (no tag): .opencode codex gemini' || fail "work untagged list: $(printf '%s\n' "$work" | grep 'not deployed')"
has "$work" 'Claude profile: work' || fail 'work Claude profile'
for p in '~/.claude/' '~/.github ←' 'plugins/{'; do
  if has "$default" "$p"; then fail "default deploys $p"; fi
done
has "$default" '~/.agents/settings.json ←' || fail 'default should still get the shared ~/.agents'
has "$default" '~/AGENTS.md ←' || fail 'default should still get ~/AGENTS.md'

# The work overlay replaces the shared item of the same name; README.md is not linked
overlay="$repo/agents/claude-profiles/work/CLAUDE.md"
[ ! -e "$overlay" ] || fail "test needs $overlay to be absent"
cp "$repo/agents/.claude/CLAUDE.md" "$overlay"
trap 'rm -f -- "$overlay"; rm -rf -- "$test_dir"' EXIT
work=$(plan work)
home=$(plan home)
rm -f -- "$overlay"
has "$work" '~/.claude/CLAUDE.md ← REPO/agents/claude-profiles/work/CLAUDE.md' || fail 'work overlay not used'
if has "$work" '~/.claude/CLAUDE.md ← REPO/agents/.claude/CLAUDE.md'; then fail 'work links both CLAUDE.md copies'; fi
has "$home" '~/.claude/CLAUDE.md ← REPO/agents/.claude/CLAUDE.md' || fail 'home picked up the work overlay'
if has "$work" 'README.md'; then fail 'overlay README.md linked'; fi

# A real run (no oh-my-zsh, no skills) links what the plan said and validates cleanly
real=$(env -i HOME="$test_dir/home" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" \
  DOTFILES_MACHINE=home bash "$repo/deploy-agents.sh" --force --skip-skills < /dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g') || fail "real run failed: $real"
if printf '%s\n' "$real" | grep -q '✗'; then fail "real run reported errors: $(printf '%s\n' "$real" | grep '✗' | head -3)"; fi
[ "$(readlink "$test_dir/home/.claude/CLAUDE.md")" = "$repo/agents/.claude/CLAUDE.md" ] || fail 'real run: ~/.claude/CLAUDE.md'
[ "$(readlink "$test_dir/home/.github")" = "$repo/agents/.github" ] || fail 'real run: ~/.github'

echo 'deploy-agents tag tests passed'
