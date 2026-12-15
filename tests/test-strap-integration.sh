#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"

test -x "$repo/script/setup"
test -x "$repo/script/strap-after-setup"
test -x "$repo/macos-setup.sh"

bash -n "$repo/script/setup"
bash -n "$repo/script/strap-after-setup"
bash -n "$repo/setup.sh"
bash -n "$repo/bootstrap.sh"
bash -n "$repo/macos-setup.sh"

setup_output="$("$repo/script/setup" --dry-run)"
grep -q 'RUNZSH=no CHSH=no bash bootstrap.sh --force --skip-npm' <<<"$setup_output"
grep -q 'setup.sh --skip-brew --dry-run' <<<"$setup_output"
grep -q 'deploy-agents.sh --force --dry-run' <<<"$setup_output"

after_output="$("$repo/script/strap-after-setup" --dry-run --apply-macos)"
grep -q 'npm i -g add-gitignore' <<<"$after_output"
grep -q 'macos-setup.sh --apply' <<<"$after_output"
grep -q 'validate-dotfiles.sh' <<<"$after_output"
grep -q -- '--exclude ".macos"' "$repo/bootstrap.sh"
grep -q -- '--exclude "llms.txt"' "$repo/bootstrap.sh"

# strap-after-setup applies macOS preferences before the final validation,
# and the README's Strap diagram must list them in the same order (#7).
assert_before() { # <first> <second> <text>
  local first second
  first="$(grep -n -m1 -F -- "$1" <<<"$3" | cut -d: -f1)"
  second="$(grep -n -m1 -F -- "$2" <<<"$3" | cut -d: -f1)"
  [[ -n "$first" && -n "$second" && "$first" -lt "$second" ]] || {
    printf 'Expected "%s" before "%s"\n' "$1" "$2" >&2
    exit 1
  }
}
assert_before 'macos-setup.sh --apply' 'validate-dotfiles.sh' "$after_output"
readme_strap="$(sed -n '/^Strap → brew bundle --global/,/^```/p' "$repo/README.md")"
assert_before 'macos-setup.sh --apply' 'validate-dotfiles.sh' "$readme_strap"

# bootstrap.sh is bash; it must not source the zsh-only ~/.zshrc (#7).
if grep -qE '^[[:space:]]*(source|\.)[[:space:]]+~/\.zshrc' "$repo/bootstrap.sh"; then
  printf 'bootstrap.sh must not source ~/.zshrc from bash\n' >&2
  exit 1
fi

macos_output="$("$repo/macos-setup.sh" --dry-run)"
grep -q '^==> security$' <<<"$macos_output"
grep -q '^==> ui$' <<<"$macos_output"
grep -q '^==> power$' <<<"$macos_output"
grep -q '^==> finder$' <<<"$macos_output"
grep -q '^==> safari$' <<<"$macos_output"
grep -q '^==> spotlight$' <<<"$macos_output"
grep -q '^==> development-tools$' <<<"$macos_output"
grep -q '^==> applications$' <<<"$macos_output"
grep -q 'Validation: defaults read NSGlobalDomain AppleShowScrollBars' <<<"$macos_output"
grep -q '"name" = "SYSTEM_PREFS"' <<<"$macos_output"
grep -q 'killall "${app}" &> /dev/null || true' <<<"$macos_output"
if grep -qE 'LSQuarantine|skip-verify|hibernatemode|sleepimage|twitter-mac|TweetbotMac' "$repo/.macos"; then
  printf 'Prohibited macOS settings are present\n' >&2
  exit 1
fi

printf 'Strap integration tests passed\n'
