#!/usr/bin/env bash
# Tests machines/load.sh (machine name, skips, tags), the profile parts it
# switches, running under another account, and setup.sh --machine.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)

if [ "${1:-}" != "--run" ]; then
  for shell in /bin/bash /bin/zsh; do
    "$shell" "$0" --run
  done
  echo 'machine profile tests passed'
  exit
fi

test_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-machines.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
# A different account name, with no Dropbox folder
HOME="$test_dir/Users/someone"
export HOME
mkdir -p "$HOME/.config/dotfiles"
DOTFILES_DIR="$repo"
export DOTFILES_DIR
unset DOTFILES_MACHINE CONSULVERSION HASHIPATH OPENAI_API_KEY GH_ENTERPRISE_TOKEN GITHUB_USER DEPENDABOT_NATIVE_HELPERS_PATH AWS_PROFILE DOTFILES_TAGS DOTFILES_SKIP DOTFILES_CLAUDE_PROFILE GEMINI_API_KEY NANOBANANA_API_KEY OLLAMA_HOST
PATH=/usr/bin:/bin:/usr/sbin:/sbin
HOST=unknown-mac HOSTNAME=unknown-mac
out="$test_dir/out"

fail() { echo "FAIL ($0): $*" >&2; exit 1; }
load() { . "$repo/machines/load.sh"; }

# Every profile name in the load order, as empty files
for name in brew python ruby go rust node perl aws azure gcloud docker kubernetes \
  vault terraform openai claude codex copilot gemini opencode grok ollama apple-fm \
  instruqt bob vscode atlasssian hashicorp rancher vagrant github obsidian untl; do
  : > "$HOME/.${name}_profile"
done

# --- machine name -----------------------------------------------------------
( load 2> "$out"; [ "$DOTFILES_MACHINE_NAME" = default ] || fail "no match: $DOTFILES_MACHINE_NAME"; [ ! -s "$out" ] || fail 'no match warned' )

( HOST=abuxton-Home-Macbook-Pro HOSTNAME=abuxton-Home-Macbook-Pro; load
  [ "$DOTFILES_MACHINE_NAME" = home ] || fail "hosts pattern: $DOTFILES_MACHINE_NAME"
  case "$DOTFILES_MACHINE_FROM" in machines/hosts*) ;; *) fail "hosts from: $DOTFILES_MACHINE_FROM" ;; esac )

printf 'work\n' > "$HOME/.config/dotfiles/machine"
( HOST=abuxton-Home-Macbook-Pro HOSTNAME=abuxton-Home-Macbook-Pro; load
  [ "$DOTFILES_MACHINE_NAME" = work ] || fail "saved name should beat hosts: $DOTFILES_MACHINE_NAME" )

( DOTFILES_MACHINE=home; load; [ "$DOTFILES_MACHINE_NAME" = home ] || fail "env should beat saved name" )

printf 'work' > "$HOME/.config/dotfiles/machine"   # no trailing newline
( load; [ "$DOTFILES_MACHINE_NAME" = work ] || fail 'saved name without newline' )

for bad in '../etc/x' 'work mac' 'nosuchmachine'; do
  printf '%s\n' "$bad" > "$HOME/.config/dotfiles/machine"
  ( load 2> "$out"; [ "$DOTFILES_MACHINE_NAME" = default ] || fail "bad name '$bad' used"
    grep -q '^⚠ dotfiles:' "$out" || fail "no warning for '$bad'" )
done
rm "$HOME/.config/dotfiles/machine"

# --- which profiles load -----------------------------------------------------
profiles() { DOTFILES_MACHINE=$1; load; dotfiles_profiles | sed "s|^$HOME/\\.||; s|_profile\$||" | tr '\n' ' '; }
has() { case " $1 " in *" $2 "*) return 0 ;; esac; return 1; }

home=$(profiles home) work=$(profiles work) work2=$(profiles work2) default=$(profiles default)
# Opt-in profiles load only with their tag
for p in bob instruqt atlasssian; do
  has "$work" "$p" || fail "work should load $p"
  ! has "$home" "$p" || fail "home loads $p"
  ! has "$default" "$p" || fail "default loads opt-in $p"
done
has "$home" openai || fail 'home should load openai'
! has "$work" openai || fail 'work loads openai'
for m in "$home" "$work" "$work2" "$default"; do
  for p in perl rust; do ! has "$m" "$p" || fail "a machine loads opt-in $p: $m"; done
  for p in aws azure gcloud docker rancher vagrant hashicorp github; do has "$m" "$p" || fail "everyday $p missing: $m"; done
done
# Agents and local models: opt-in per machine
for p in claude codex copilot gemini opencode grok ollama apple-fm; do
  has "$home" "$p" || fail "home should load $p"
  ! has "$default" "$p" || fail "default loads agent $p"
done
for m in "$work" "$work2"; do
  for p in claude copilot; do has "$m" "$p" || fail "work Mac should load $p: $m"; done
  for p in codex gemini opencode grok ollama apple-fm; do ! has "$m" "$p" || fail "work Mac loads $p: $m"; done
done
case "$home" in *"openai claude codex copilot gemini opencode grok ollama apple-fm "*) ;; *) fail "agent order: $home" ;; esac
claude_profile_of() { ( DOTFILES_MACHINE=$1; load; printf '%s' "${DOTFILES_CLAUDE_PROFILE:-none}" ); }
[ "$(claude_profile_of home)" = home ] || fail "home Claude profile: $(claude_profile_of home)"
[ "$(claude_profile_of work)" = work ] && [ "$(claude_profile_of work2)" = work ] || fail 'work Macs should use the work Claude profile'
[ "$(claude_profile_of default)" = none ] || fail 'default has a Claude profile'
for p in work home; do [ -d "$repo/agents/claude-profiles/$p" ] || fail "missing agents/claude-profiles/$p"; done
( DOTFILES_MACHINE=default; load; DOTFILES_TAGS="rust"; has "$(dotfiles_profiles | tr '\n' ' ')" "$HOME/.rust_profile" || fail 'rust tag did not load rust' )
( DOTFILES_MACHINE=default; load; DOTFILES_SKIP="vagrant"; ! has "$(dotfiles_profiles | tr '\n' ' ')" "$HOME/.vagrant_profile" || fail 'skip did not drop vagrant' )

if [ -n "${ZSH_VERSION:-}" ]; then
  case "$default" in "brew python ruby go node aws "*) ;; *) fail "zsh order: $default" ;; esac
else
  case " $default " in *" python "*|*" node "*) fail "bash loads a zsh-only profile: $default" ;; esac
  case "$default" in "brew ruby go aws "*) ;; *) fail "bash order: $default" ;; esac
fi
rm "$HOME/.untl_profile"
case " $(profiles default) " in *" untl "*) fail 'listed a missing profile' ;; esac

# --- tags ---------------------------------------------------------------------
tags_of() { ( DOTFILES_MACHINE=$1; load; printf '%s' "$DOTFILES_TAGS" ) | tr -s ' ' | sed 's/^ //'; }
[ "$(tags_of home)" = 'openai octoprint claude codex copilot gemini opencode grok apple-fm ollama' ] || fail "home tags: $(tags_of home)"
[ "$(tags_of work)" = 'bob instruqt atlasssian consul nomad vault-ent ghe hashicorp-work claude copilot' ] || fail "work tags: $(tags_of work)"
[ "$(tags_of work2)" = 'mongodb mdbai claude copilot' ] || fail "work2 tags: $(tags_of work2)"
( DOTFILES_MACHINE=work; load; ! dotfiles_has cons || fail 'partial tag matched' )
# Every tag a machine uses is listed in machines/tags, and a typo is reported
for m in "$repo"/machines/*.sh; do
  m=${m##*/}; m=${m%.sh}; [ "$m" = load ] && continue
  ( DOTFILES_MACHINE=$m; load; [ -z "$(dotfiles_unknown_tags)" ] || fail "$m uses unlisted tags: $(dotfiles_unknown_tags)" )
done
( DOTFILES_MACHINE=home; load; DOTFILES_TAGS="openai octoprnt"; [ "$(dotfiles_unknown_tags)" = octoprnt ] || fail 'typo tag not reported'
  dotfiles_machine | grep -q '^⚠ tags not in machines/tags: octoprnt' || fail 'dotfiles_machine did not warn about the typo' )

# --- profile parts switched by tags -----------------------------------------
hashi() { # $1 = machine; prints what .hashicorp_profile set
  ( set +eu; DOTFILES_MACHINE=$1; load
    . "$repo/.hashicorp_profile" > /dev/null 2>&1 || true
    for a in consul-ent hashi-up tecli doormat-help-acc tf tg; do alias "$a" > /dev/null 2>&1 && echo "$a"; done
    [ -n "${CONSULVERSION:-}" ] && echo CONSULVERSION
    [ -n "${DEPENDABOT_NATIVE_HELPERS_PATH:-}" ] && echo dependabot
    typeset -f _doormat > /dev/null 2>&1 && echo doormat
    case ":$PATH:" in *instruqt*) echo instruqt-path ;; esac
    true ) | tr '\n' ' '
}
[ "$(hashi work)" = 'consul-ent hashi-up tecli doormat-help-acc tf tg CONSULVERSION dependabot doormat instruqt-path ' ] || fail "work hashicorp parts: $(hashi work)"
[ "$(hashi home)" = 'tf tg ' ] || fail "home hashicorp parts: $(hashi home)"
for gone in hashiqube hashicorp_health hashicorp_ipv6_disable hq-vault hq-open tfx; do
  if grep -q "$gone" "$repo/.hashicorp_profile"; then fail ".hashicorp_profile still has $gone"; fi
done
python_aliases() { ( set +eu; DOTFILES_MACHINE=$1; load; . "$repo/.python_profile" > /dev/null 2>&1 || true; alias octoprint > /dev/null 2>&1 && echo octoprint; true ); }
[ "$(python_aliases home)" = octoprint ] || fail 'home lacks octoprint aliases'
[ -z "$(python_aliases work)" ] || fail 'work has octoprint aliases'
aws_default() { ( set +eu; unset AWS_PROFILE; DOTFILES_MACHINE=$1; load; . "$repo/.aws_profile" > /dev/null 2>&1 || true; printf '%s' "${AWS_PROFILE:-unset}" ); }
[ "$(aws_default home)" = lv426 ] || fail "home AWS_PROFILE: $(aws_default home)"
[ "$(aws_default work)" = unset ] || fail "work AWS_PROFILE: $(aws_default work)"
( AWS_PROFILE=other; DOTFILES_MACHINE=home; load; . "$repo/.aws_profile" > /dev/null 2>&1 || true; [ "$AWS_PROFILE" = other ] || fail 'machine default overrode AWS_PROFILE' )
mkdir -p "$HOME/Dropbox/profile/github" && printf 'ghe-token\n' > "$HOME/Dropbox/profile/github/github-enterprise-pat"
ghe() { ( set +eu; unset GH_ENTERPRISE_TOKEN; DOTFILES_MACHINE=$1; load; . "$repo/.github_profile" > /dev/null 2>&1; printf '%s' "${GH_ENTERPRISE_TOKEN:-unset}" ); }
[ "$(ghe work)" = ghe-token ] || fail "work GH_ENTERPRISE_TOKEN: $(ghe work)"
[ "$(ghe home)" = unset ] || fail 'home got GH_ENTERPRISE_TOKEN'
mkdir -p "$HOME/Dropbox/profile/google" && printf '# HF_TOKEN=x\nGOOGLE_API_KEY="g-key"\nGOOGLE_PROJECT_ID=p\n' > "$HOME/Dropbox/profile/google/.env"
( unset GEMINI_API_KEY NANOBANANA_API_KEY; . "$repo/.gemini_profile"; [ "$GEMINI_API_KEY" = g-key ] && [ "$NANOBANANA_API_KEY" = g-key ] || fail "gemini key: ${GEMINI_API_KEY:-unset}" )
rm -r "$HOME/Dropbox"
( unset GEMINI_API_KEY NANOBANANA_API_KEY; . "$repo/.gemini_profile"; [ -z "${GEMINI_API_KEY+set}" ] || fail 'GEMINI_API_KEY set without its file' )

# --- another account, no Dropbox ---------------------------------------------
printf '[github]\n\tuser = work-login\n' > "$HOME/.gitconfig"
for p in openai bob atlasssian github; do
  ( . "$repo/.${p}_profile" ) > "$out" 2>&1 || true
  if grep -qi 'no such file' "$out"; then fail ".${p}_profile errors without Dropbox: $(head -1 "$out")"; fi
done
( . "$repo/.openai_profile" 2>/dev/null; [ -z "${OPENAI_API_KEY+set}" ] || fail 'OPENAI_API_KEY set without its file' )
( . "$repo/.github_profile" > /dev/null 2>&1; [ "$GITHUB_USER" = work-login ] || fail "GITHUB_USER=$GITHUB_USER"
  [ -z "${GH_ENTERPRISE_TOKEN+set}" ] || fail 'GH_ENTERPRISE_TOKEN set without its file' )
( . "$repo/.perl_profile"; case "$PERL5LIB" in "$HOME/perl5/"*) ;; *) fail "perl not under HOME: $PERL5LIB" ;; esac )
for f in .zshrc .bash_profile .gitconfig .perl_profile .python_profile .openai_profile .hashicorp_profile .github_profile; do
  if grep -v '^[[:space:]]*#' "$repo/$f" | grep -q '/Users/abuxton'; then fail "$f hard-codes /Users/abuxton"; fi
done

# --- Obsidian vaults ---------------------------------------------------------
vaults_of() { ( DOTFILES_MACHINE=$1; load; dotfiles_obsidian_vaults ) | sed "s|$HOME|~|g" | tr '\n' ';'; }
[ "$(vaults_of home)" = 'memory memory ~/src/obsidian/memory;' ] || fail "home vaults: $(vaults_of home)"
[ "$(vaults_of work)" = 'memory memory ~/src/obsidian/memory;repo abuxton/obsidian-vault-hashicorp ~/src/github.com/abuxton/obsidian-vault-hashicorp;' ] || fail "work vaults: $(vaults_of work)"
[ "$(vaults_of default)" = '' ] || fail "default vaults: $(vaults_of default)"
# Private vaults come only from the local list; bad lines are dropped with a warning
mkdir -p "$HOME/.config/dotfiles"
printf '# comment\nsync Private_Vault\nrepo someone/private-vault\nsync ../escape\nrepo a/b/c\nbogus x\n' > "$HOME/.config/dotfiles/obsidian"
v=$( ( DOTFILES_MACHINE=work2; load; dotfiles_obsidian_vaults ) 2> "$out" | sed "s|$HOME|~|g" | tr '\n' ';')
[ "$v" = 'memory memory ~/src/obsidian/memory;sync Private_Vault ~/src/obsidian/Private_Vault;repo someone/private-vault ~/src/github.com/someone/private-vault;' ] || fail "work2 vaults: $v"
[ "$(grep -c 'ignoring Obsidian vault line' "$out")" -eq 3 ] || fail "bad vault lines not reported: $(cat "$out")"
rm "$HOME/.config/dotfiles/obsidian"
# No machine file names a private vault: only memory and public repos are in the repo
if for m in "$repo"/machines/*.sh; do [ "${m##*/}" = load.sh ] || grep -hE '^DOTFILES_OBSIDIAN_' "$m"; done | sed 's/^[^=]*="\([^"]*\)".*/\1/' | grep -vxE '(memory|abuxton/obsidian-vault-hashicorp)?'; then fail 'a machine file names a vault that may be private'; fi
# OBSIDIAN_VAULT_PATH only once the memory vault has notes
mem() { ( set +eu; unset OBSIDIAN_VAULT_PATH; DOTFILES_MACHINE=$1; load; . "$repo/.obsidian_profile"; printf '%s' "${OBSIDIAN_VAULT_PATH:-unset}" ); }
[ "$(mem home)" = unset ] || fail 'OBSIDIAN_VAULT_PATH set for a missing vault'
mkdir -p "$HOME/src/obsidian/memory/.obsidian" && : > "$HOME/src/obsidian/memory/.obsidian/x.md"
[ "$(mem home)" = unset ] || fail 'OBSIDIAN_VAULT_PATH set for a vault with no notes'
: > "$HOME/src/obsidian/memory/Home.md"
[ "$(mem home)" = "$HOME/src/obsidian/memory" ] || fail "home OBSIDIAN_VAULT_PATH: $(mem home)"
[ "$(mem default)" = unset ] || fail 'default got OBSIDIAN_VAULT_PATH'
rm -r "$HOME/src/obsidian"

# --- setup.sh --machine and the machine gitconfig ---------------------------
# Only bash runs setup.sh
if [ -z "${ZSH_VERSION:-}" ]; then
  ln -sf "$repo/.gitconfig" "$HOME/.gitconfig"
  gitc() { GIT_CONFIG_NOSYSTEM=1 git config --global --includes --get "$1" || true; }
  setup() { # $1 = --machine value or ""; runs setup_machine in a subshell
    ( set +e; SETUP_SH_NO_MAIN=1 . "$repo/setup.sh" > /dev/null; MACHINE=$1 DRY_RUN=${DRY:-false}
      setup_machine ) > "$out" 2>&1
  }
  conf="$HOME/.config/dotfiles"

  DRY=true setup work || fail "dry run failed: $(cat "$out")"
  [ ! -e "$conf/machine" ] && [ ! -e "$conf/machine.gitconfig" ] || fail 'dry run wrote files'

  setup work || fail "setup --machine work: $(cat "$out")"
  [ "$(cat "$conf/machine")" = work ] || fail 'machine name not saved'
  [ "$(readlink "$conf/machine.gitconfig")" = "$repo/machines/work.gitconfig" ] || fail 'work gitconfig not linked'
  [ "$(gitc core.hooksPath)" = /opt/vault-radar/hooks ] || fail 'work lacks Vault Radar hooks'

  setup home || fail "setup --machine home: $(cat "$out")"
  [ "$(cat "$conf/machine")" = home ] || fail 'machine name not changed to home'
  [ -z "$(gitc core.hooksPath)" ] || fail 'home has Vault Radar hooks'
  [ "$(GIT_CONFIG_NOSYSTEM=1 git config --global --includes --get-all credential.helper | tail -1)" = /usr/local/share/gcm-core/git-credential-manager ] || fail 'home credential helper'
  [ "$(GIT_CONFIG_NOSYSTEM=1 git config --global --includes --type=path --get user.signingkey)" = "$HOME/.ssh/id_ed25519_github.pub" ] || fail 'signing key not under HOME'

  setup '' || fail "setup with saved name: $(cat "$out")"
  grep -q "Machine: home (from $conf/machine)" "$out" || fail "saved name not reused: $(cat "$out")"

  # A machine gitconfig overrides the shared identity
  printf '[github]\n\tuser = work-login\n[user]\n\temail = me@work.example\n' > "$test_dir/id.gitconfig"
  ln -sf "$test_dir/id.gitconfig" "$conf/machine.gitconfig"
  [ "$(gitc github.user)" = work-login ] && [ "$(gitc user.email)" = me@work.example ] || fail 'machine gitconfig did not override identity'

  rm -r "$conf"
  HOST=abuxton-Home-Macbook-Pro HOSTNAME=abuxton-Home-Macbook-Pro setup '' || fail "setup from hosts: $(cat "$out")"
  [ "$(cat "$conf/machine")" = home ] || fail 'hosts name not saved'

  for bad in nosuchmachine '../x'; do
    if setup "$bad"; then fail "setup accepted machine '$bad'"; fi
  done
  [ "$(cat "$conf/machine")" = home ] || fail 'bad --machine changed the saved name'

  # Run through a symlink (like ~/src/dotfiles): links still use the real path
  mkdir -p "$test_dir/src"
  ln -s "$repo" "$test_dir/src/dotfiles"
  ( set +e; SETUP_SH_NO_MAIN=1 . "$test_dir/src/dotfiles/setup.sh" > /dev/null; MACHINE=work DRY_RUN=false
    setup_machine ) > "$out" 2>&1 || fail "setup via symlink: $(cat "$out")"
  [ "$(readlink "$conf/machine.gitconfig")" = "$(cd "$repo" && pwd -P)/machines/work.gitconfig" ] \
    || fail "setup via symlink linked $(readlink "$conf/machine.gitconfig")"

  # setup_obsidian: folders for Sync vaults, clones for repo vaults, private list made once
  remotes="$test_dir/remotes"
  mkdir -p "$remotes/abuxton" "$remotes/someone"
  for r in abuxton/obsidian-vault-hashicorp someone/private-vault; do
    git -c init.templateDir= init -q "$remotes/$r.src" && git -C "$remotes/$r.src" -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -q --allow-empty -m init
    git -c init.templateDir= clone -q --bare "$remotes/$r.src" "$remotes/$r.git"
  done
  obs() { # $1 = machine; runs setup_obsidian
    ( set +e; SETUP_SH_NO_MAIN=1 . "$repo/setup.sh" > /dev/null; SETUP_MACHINE_NAME=$1 DRY_RUN=${DRY:-false}
      DOTFILES_GITHUB_CLONE_BASE="$remotes/" setup_obsidian ) > "$out" 2>&1
  }
  rm -f "$conf/obsidian"
  DRY=true obs work || fail "obsidian dry run: $(cat "$out")"
  [ ! -e "$HOME/src/obsidian" ] && [ ! -e "$HOME/src/github.com" ] && [ ! -e "$conf/obsidian" ] || fail 'obsidian dry run changed files'
  obs work || fail "setup_obsidian: $(cat "$out")"
  [ -d "$HOME/src/obsidian/memory" ] || fail 'memory vault folder not made'
  [ -d "$HOME/src/github.com/abuxton/obsidian-vault-hashicorp/.git" ] || fail 'public vault repo not cloned'
  [ "$(stat -f %Lp "$conf/obsidian")" = 600 ] || fail 'private vault list not created 600'
  grep -q 'Settings → Sync' "$out" || fail 'no Obsidian Sync instructions for the empty vault'
  if grep -vqE '^#' "$conf/obsidian"; then fail 'template lists a vault'; fi
  printf 'sync Work_Notes\nrepo someone/private-vault\n' >> "$conf/obsidian"
  obs work2 || fail "setup_obsidian work2: $(cat "$out")"
  [ -d "$HOME/src/obsidian/Work_Notes" ] && [ -d "$HOME/src/github.com/someone/private-vault/.git" ] || fail 'private vaults not set up'
  [ "$(grep -cx 'sync Work_Notes' "$conf/obsidian")" -eq 1 ] || fail 'setup rewrote the private list'
  obs work2 || fail 'setup_obsidian not idempotent'
  grep -q 'already cloned' "$out" || fail 'second run did not see the clone'
  mkdir -p "$HOME/src/github.com/someone/notgit" && : > "$HOME/src/github.com/someone/notgit/file"
  printf 'repo someone/notgit\n' >> "$conf/obsidian"
  obs work2 || fail 'setup_obsidian failed on a non-git folder'
  grep -q 'not a git clone; left alone' "$out" || fail 'non-git folder not reported'
  [ -e "$HOME/src/github.com/someone/notgit/file" ] || fail 'non-git folder touched'

  # setup_tools: mdbai (work2) from the tap, grok (home) with xAI's installer, only when missing
  tbin="$test_dir/toolbin" tcalls="$test_dir/toolcalls"
  mkdir -p "$tbin"
  # shellcheck disable=SC2016 # $0 and $* are for the fake scripts to expand
  for c in brew curl; do printf '#!/bin/sh\necho "$0 $*" >> "%s"\n' "$tcalls" > "$tbin/$c"; chmod +x "$tbin/$c"; done
  tools() { # $1 = machine; runs setup_tools with the fake brew and curl
    : > "$tcalls"
    ( set +e; SETUP_SH_NO_MAIN=1 . "$repo/setup.sh" > /dev/null; SETUP_MACHINE_NAME=$1 DRY_RUN=${DRY:-false}
      PATH="$tbin:$PATH" DOTFILES_GROK_INSTALL_URL=file:///nowhere setup_tools ) > "$out" 2>&1
  }
  DRY=true tools work2 || fail "tools dry run: $(cat "$out")"
  [ ! -s "$tcalls" ] || fail "tools dry run ran: $(cat "$tcalls")"
  grep -q 'mdbai: would run brew tap abuxton/mdbai' "$out" || fail "no mdbai dry-run line: $(cat "$out")"
  tools work2 || fail "setup_tools work2: $(cat "$out")"
  grep -q 'brew tap abuxton/mdbai https://github.com/abuxton/mdbai' "$tcalls" && grep -q 'brew trust abuxton/mdbai' "$tcalls" \
    && grep -q 'brew install mdbai' "$tcalls" || fail "mdbai not installed from the tap: $(cat "$tcalls")"
  if grep -q curl "$tcalls"; then fail 'work2 installed grok'; fi
  tools home || fail "setup_tools home: $(cat "$out")"
  grep -q 'curl -fsSL file:///nowhere' "$tcalls" || fail "grok installer not run: $(cat "$tcalls")"
  if grep -q brew "$tcalls"; then fail 'home installed mdbai'; fi
  tools work || fail "setup_tools work: $(cat "$out")"
  [ ! -s "$tcalls" ] || fail "work installed something: $(cat "$tcalls")"
  # Already installed: nothing runs
  printf '#!/bin/sh\n' > "$tbin/mdbai"; chmod +x "$tbin/mdbai"
  mkdir -p "$HOME/.grok/bin"; printf '#!/bin/sh\n' > "$HOME/.grok/bin/grok"; chmod +x "$HOME/.grok/bin/grok"
  tools work2 || fail "setup_tools work2 installed: $(cat "$out")"
  [ ! -s "$tcalls" ] || fail "reinstalled mdbai: $(cat "$tcalls")"
  tools home || fail "setup_tools home installed: $(cat "$out")"
  [ ! -s "$tcalls" ] || fail "reinstalled an installed tool: $(cat "$tcalls")"
  grep -q 'grok: already installed' "$out" || fail 'installed grok not seen'
  rm -r "$HOME/.grok" "$tbin/mdbai"
  # No Homebrew: warn and carry on
  rm "$tbin/brew"
  ( set +e; SETUP_SH_NO_MAIN=1 . "$repo/setup.sh" > /dev/null; SETUP_MACHINE_NAME=work2 DRY_RUN=false
    PATH="$tbin:/bin" setup_tools ) > "$out" 2>&1 || fail 'setup_tools failed without brew'
  grep -q 'mdbai: Homebrew is missing' "$out" || fail "no warning without brew: $(cat "$out")"

fi
