#!/usr/bin/env bash
# ============================================================================
# setup.sh - Local Environment Configuration & Dotfile Management
# ============================================================================
#
# PURPOSE:
#   Configure local shell environment, create symlinks, and manage context-specific
#   profiles. This script is run AFTER bootstrap.sh to complete environment setup.
#   It is fully idempotent - can be run multiple times safely.
#
# USAGE:
#   bash setup.sh           # Run interactive setup
#   bash setup.sh --dry-run # Preview changes without applying
#   bash setup.sh --skip-brew # Skip Homebrew management when Strap owns it
#   bash setup.sh --help    # Show this help message
#
# RELATIONSHIP WITH bootstrap.sh:
#   bootstrap.sh is FIRST (repo sync + rsync deploy)
#   setup.sh is SECOND (symlinks + profiles + configuration)
#
#   When invoked by Strap through script/setup, Strap owns the Homebrew Bundle
#   lifecycle. In that case setup.sh must still configure dotfiles, but must
#   not prompt for or independently install the Brewfile. The --skip-brew flag
#   makes that ownership explicit while preserving the existing standalone
#   workflow.
#
#   Typical workflow:
#     1. bash bootstrap.sh     ← git pull, rsync, oh-my-zsh, npm globals
#     2. bash setup.sh         ← symlinks, profiles, directories, validation
#     3. Edit ~/.bash_secrets  ← add credentials
#     4. Start new shell       ← profiles load
#
# RESPONSIBILITIES:
#
#   1. DIRECTORY CREATION
#      - Creates ~/.functions.d for modular shell functions
#      - Creates ~/.config for application configurations
#      - Creates ~/.dotfiles.backup for backup storage
#      - Idempotent: safe to rerun (mkdir -p is idempotent)
#      Full responsibility: All required directories exist
#
#   2. SECRETS TEMPLATE CREATION
#      - Creates ~/.bash_secrets if not already present
#      - Uses template from templates/bash_secrets_template
#      - Sets permissions to 600 (owner read/write only)
#      - Prevents accidental credential storage in version control
#      - Non-destructive: never overwrites existing secrets
#      Full responsibility: Secrets file template available for editing
#
#   3. DOTFILE SYMLINKS
#      - Creates symlinks for all config files (.bash_profile, .zshrc, etc.)
#      - Source: $DOTFILES_DIR/<dotfile>
#      - Target: $HOME/<dotfile>
#      - Benefit: Edits in repo are immediately available to shell
#      - Backup-safe: existing files backed up before symlinking
#      Full responsibility: All dotfiles accessible via symlinks
#
#   4. PROFILE FILE SYMLINKS
#      - Creates symlinks for all .*_profile files (context-specific)
#      - Example files: .python_profile, .ruby_profile, .aws_profile, etc.
#      - Source: $DOTFILES_DIR/.*_profile
#      - Target: $HOME/.*_profile
#      - Purpose: Context-specific configurations (language managers, CLIs)
#      - 22 profiles currently managed: language tools, cloud, devops, etc.
#      Full responsibility: All profiles deployed and ready for sourcing
#
#   5. CONVENIENCE SYMLINKS
#      - Creates .dotfiles → repo directory (easy repo access)
#      - Creates .ssh → config directory (SSH config access)
#      - Benefit: Quick navigation to repo and SSH configs
#      Full responsibility: Convenience symlinks in place
#
#   6. FUNCTION MODULE COPYING
#      - Copies all .*.sh files from common/bin/ to ~/.functions.d/
#      - Makes shell functions available to both bash and zsh
#      - Benefit: Modular shell functions instead of monolithic rc file
#      - Idempotent: copies overwrite previous versions
#      Full responsibility: All shell functions available
#
#   7. PROFILE SOURCING CONFIGURATION
#      - Configures .bash_profile to explicitly source all .*_profile files
#      - Configures .zshrc to explicitly source all .*_profile files
#      - Handles shell-specific profiles (zsh-specific have conditions)
#      - Manages loading order (language managers first, etc.)
#      Full responsibility: Profiles load in correct order in both shells
#
#   8. COMPREHENSIVE VALIDATION
#      - Checks if setup is complete and working
#      - Verifies symlinks point to correct locations
#      - Tests shell configuration (bash, zsh)
#      - Validates profiles are sourcing correctly
#      - Validates function modules are loaded
#      Full responsibility: Setup is valid and ready to use
#
#   9. OPTIONAL HOMEBREW SETUP
#      - Offers to run brewfile-setup.sh to manage Homebrew packages
#      - Separate script manages system package installation
#      - Non-blocking: setup.sh completes even if skipped
#      Full responsibility: User can choose Homebrew setup
#
# DEPLOYMENT PHASES (what happens when you run setup.sh):
#   Phase 1: Parse arguments & validate
#   Phase 2: Create required directories
#   Phase 3: Create secrets template
#   Phase 4: Create symlinks for dotfiles
#   Phase 5: Create symlinks for profiles (4.1 new in this iteration)
#   Phase 6: Create convenience symlinks
#   Phase 7: Copy function modules
#   Phase 8: Run comprehensive validation
#   Phase 9: Offer Homebrew setup
#   Phase 10: Show completion summary
#
# IDEMPOTENCY & SAFETY:
#   ✓ Can be run multiple times without issues
#   ✓ All directory creates use mkdir -p (safe if exist)
#   ✓ All symlinks by create_symlink() handle conflicts
#   ✓ All existing files backed up to ~/.dotfiles.backup
#   ✓ Dry-run mode (--dry-run) shows what would happen
#   ✓ No data loss - all originals preserved
#
# COMPARISON WITH bootstrap.sh:
#   ┌─────────────────────────┬──────────────┬──────────────┐
#   │ Aspect                  │ bootstrap.sh │ setup.sh     │
#   ├─────────────────────────┼──────────────┼──────────────┤
#   │ Git operations          │ YES          │ NO           │
#   │ Creates symlinks        │ NO           │ YES          │
#   │ Rsync deployment        │ YES          │ NO           │
#   │ Creates backups         │ NO           │ YES          │
#   │ Dry-run capability      │ NO           │ YES (--dry-run) │
#   │ Idempotent              │ CAUTION      │ YES (fully)  │
#   │ Can overwrite files     │ YES (rsync)  │ NO (backed up) │
#   │ Safe to re-run          │ Use caution  │ Always safe  │
#   │ Installs shell utils    │ YES          │ NO           │
#   │ Handles profiles        │ Rsync only   │ Explicit     │
#   └─────────────────────────┴──────────────┴──────────────┘
#
# DRY-RUN MODE (--dry-run):
#   Shows exactly what would happen without making changes:
#     bash setup.sh --dry-run
#
#   Output shows:
#     ✓ What directories would be created
#     ✓ What files would be backed up
#     ✓ What symlinks would be created
#     ✓ Where profiles would be deployed
#     ✓ Validation results
#
#   No actual files are modified.
#
# BACKUPS:
#   Location: ~/.dotfiles.backup
#   Format: ~/.dotfiles.backup/<filename>.backup.<timestamp>
#   Why: Preserve existing files in case of conflicts
#   Restore: cp ~/.dotfiles.backup/<backup> ~/<original>
#
# EXTENDING setup.sh:
#   To add new symlinks:
#     1. Add file to openspec/changes/audit-profile-deployment-package-managers/
#     2. Update DOTFILES array in main()
#     3. Run: bash setup.sh --dry-run (verify)
#     4. Run: bash setup.sh (apply)
#
#   To add new profiles:
#     1. Create new .*_profile file in dotfiles repo
#     2. Run: bash setup.sh (automatically symlinks)
#     3. Run: source ~/.zshrc (or bash -l)
#
# TROUBLESHOOTING:
#   Q: "symlink exists" error?
#   A: Run setup.sh again - it handles existing symlinks
#
#   Q: Profiles not loading?
#   A: Check: ls -la ~/.python_profile (should be symlink)
#      Run: bash setup.sh to recreate
#      Debug: source ~/.bash_profile 2>&1 | grep -i error
#
#   Q: Restore backed-up file?
#   A: cp ~/.dotfiles.backup/<name>.backup.<ts> ~/<name>
#
#   Q: How to force re-run all symlink creation?
#   A: bash setup.sh (always safe, recreates as needed)
#
# ============================================================================

set -e  # Exit on error

# pwd -P: run via a symlink such as ~/src/dotfiles, links still point at ~/.dotfiles
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUP_DIR="$HOME/.dotfiles.backup"
TIMESTAMP=$(date +%s)
DRY_RUN=false
SKIP_BREW=false
MACHINE=""
SETUP_MACHINE_NAME=""

# Color output for clarity
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
  echo -e "${GREEN}ℹ${NC} $1"
}

log_warn() {
  echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
  echo -e "${RED}✗${NC} $1"
}

log_success() {
  echo -e "${GREEN}✓${NC} $1"
}

# Show help message
show_help() {
  cat <<'EOF'
Setup Script - Configure macOS Dotfiles

USAGE:
  source setup.sh                 # Interactive setup with prompts
  bash setup.sh                   # Executable setup
  bash setup.sh --dry-run         # Preview changes without applying
  bash setup.sh --help            # Show this help message

OPTIONS:
  --dry-run                       Show what would be done without making changes
  --skip-brew                     Skip Homebrew management when Strap owns it
  --machine NAME                  Name this Mac (machines/NAME.sh): which
                                  profiles and git settings it gets. Without
                                  it, the saved name or machines/hosts is used
  --help                          Display this help message

WHAT THE SCRIPT DOES:
  1. Creates required directories (~/.functions.d, ~/.config)
  2. Creates ~/.bash_secrets from template (with 600 permissions)
  3. Creates symlinks for all dotfiles
  4. Creates convenience symlinks (.dotfiles, .ssh)
  5. Copies function modules to ~/.functions.d
  6. Validates basic setup
  7. Offers optional Homebrew setup
  8. Runs comprehensive validation
  9. Configures macOS security (Touch ID for sudo, FileVault check)

BACKUPS:
  Existing files are backed up to: ~/.dotfiles.backup
  You can restore from backups if needed.

EXAMPLES:
  # Standard setup
  bash setup.sh

  # Preview changes
  bash setup.sh --dry-run

  # Set up a work Mac
  bash setup.sh --machine work

  # Get help
  bash setup.sh --help

For detailed migration guide, see: docs/MIGRATION.md
EOF
}

# Parse command-line arguments
parse_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run)
        DRY_RUN=true
        shift
        ;;
      --skip-brew)
        SKIP_BREW=true
        shift
        ;;
      --machine)
        if [ $# -lt 2 ] || [ -z "$2" ]; then
          log_error "--machine needs a name (see machines/)"
          exit 1
        fi
        MACHINE="$2"
        shift 2
        ;;
      --help)
        show_help
        exit 0
        ;;
      *)
        log_error "Unknown option: $1"
        show_help
        exit 1
        ;;
    esac
  done
}

# Create backup before modifying existing files
backup_file() {
  local src="$1"
  local target="$2"

  if [ -e "$target" ] && ! [ -L "$target" ]; then
    if [ "$DRY_RUN" = false ]; then
      mkdir -p "$BACKUP_DIR"
      cp -r "$target" "$BACKUP_DIR/$(basename $target).backup.$TIMESTAMP"
    fi
    log_warn "Backed up existing $(basename $target) to $BACKUP_DIR"
  fi
}

# Deploy ~/.ssh as a real local directory whose entries are symlinks into
# $1, the synced source (e.g. Dropbox). The source stays the single copy.
#
# The directory itself must not be a symlink: OpenSSH 10.x's ssh-agent
# creates its sockets in ~/.ssh/agent, and macOS privacy protection (TCC)
# stops the launchd agent from opening a ~/.ssh that resolves into
# ~/Library/CloudStorage. It then exits 255 in a respawn loop and every
# ssh/git call that uses the agent hangs. agent/ is therefore never linked.
#
# Entries added to the source later are picked up by re-running setup.sh.
# Files created directly in ~/.ssh stay local (not synced).
link_ssh_dir() {
  local src="$1"
  local target="$HOME/.ssh"
  local entry name was_link=false

  if [ -L "$target" ]; then
    was_link=true
    if [ "$DRY_RUN" = false ]; then
      rm "$target"   # removes only the link; the source is untouched
    fi
    log_info "Replacing directory symlink $target with a local directory"
  elif [ -e "$target" ] && ! [ -d "$target" ]; then
    backup_file "$src" "$target"
    if [ "$DRY_RUN" = false ]; then
      rm "$target"
    fi
  fi

  if [ "$DRY_RUN" = false ]; then
    mkdir -p "$target"
    chmod 700 "$target"
  fi

  for entry in "$src"/* "$src"/.[!.]*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    name=$(basename "$entry")
    case "$name" in
      agent|.DS_Store|.ssh) continue ;;  # sockets, Finder metadata, self-links
    esac
    if [ "$DRY_RUN" = true ] && [ "$was_link" = true ]; then
      # ~/.ssh still resolves to $src, so create_symlink would misreport.
      log_info "Would link: $target/$name → $entry"
      continue
    fi
    create_symlink "$entry" "$target/$name"
  done
}

# Create symlink, handling existing files
create_symlink() {
  local src="$1"
  local target="$2"
  local name=$(basename "$src")

  # Check if file exists
  if [ -L "$target" ]; then
    # It's a symlink, update if pointing to wrong location
    if [ "$(readlink "$target")" != "$src" ]; then
      if [ "$DRY_RUN" = false ]; then
        rm "$target"
        ln -s "$src" "$target"
      fi
      log_info "Updated symlink: $target → $src"
    else
      log_info "Symlink already correct: $name"
    fi
  elif [ -e "$target" ]; then
    # It exists and it's not a symlink
    backup_file "$src" "$target"
    if [ "$DRY_RUN" = false ]; then
      # -r: some targets are directories (e.g. .skillshub). A plain rm failed
      # on them and, under set -e, aborted setup.sh before the profile,
      # function and validation steps. backup_file has already copied it.
      rm -r "$target"
      ln -s "$src" "$target"
    fi
    log_info "Created symlink: $target → $src"
  else
    # File doesn't exist, create symlink
    if [ "$DRY_RUN" = false ]; then
      ln -s "$src" "$target"
    fi
    log_info "Created symlink: $target → $src"
  fi
}

# Name this machine and link its git settings (see machines/README.md).
# The name comes from --machine, else the saved name, else machines/hosts.
setup_machine() {
  local conf="$HOME/.config/dotfiles" name="$MACHINE" from="--machine" saved=""
  [ -r "$conf/machine" ] && saved="$(head -n 1 "$conf/machine")"
  if [ -z "$name" ] && [ -n "$saved" ]; then
    name="$saved" from="$conf/machine"
  fi
  if [ -z "$name" ]; then
    name="$(env -u DOTFILES_MACHINE HOME="$HOME" DOTFILES_DIR="$DOTFILES_DIR" \
      bash -c '. "$DOTFILES_DIR/machines/load.sh" 2>/dev/null; echo "$DOTFILES_MACHINE_NAME"')"
    from="machines/hosts"
  fi
  case "$name" in
    ''|*[!A-Za-z0-9_-]*)
      log_error "Invalid machine name '$name' (letters, digits, - and _ only)"
      return 1 ;;
  esac
  if [ ! -f "$DOTFILES_DIR/machines/$name.sh" ]; then
    log_error "No machines/$name.sh. Machines: $(cd "$DOTFILES_DIR/machines" && ls ./*.sh | sed 's|^\./||; s|\.sh$||' | grep -v '^load$' | tr '\n' ' ')"
    return 1
  fi
  log_info "Machine: $name (from $from)"
  SETUP_MACHINE_NAME="$name"

  if [ "$name" != "$saved" ]; then
    if [ "$DRY_RUN" = false ]; then
      mkdir -p "$conf"
      printf '%s\n' "$name" > "$conf/machine"
    fi
    log_info "Saved machine name to $conf/machine"
  fi

  if [ -f "$DOTFILES_DIR/machines/$name.gitconfig" ]; then
    [ "$DRY_RUN" = false ] && mkdir -p "$conf"
    create_symlink "$DOTFILES_DIR/machines/$name.gitconfig" "$conf/machine.gitconfig"
  elif [ -L "$conf/machine.gitconfig" ]; then
    [ "$DRY_RUN" = false ] && rm "$conf/machine.gitconfig"
    log_info "Removed $conf/machine.gitconfig (no machines/$name.gitconfig)"
  fi
}

# Obsidian vaults for this machine (machines/load.sh: dotfiles_obsidian_vaults).
# Creates ~/src/obsidian and each Sync vault's folder, clones git vaults, and
# makes the private list ~/.config/dotfiles/obsidian if it is missing. Sync
# vaults are filled by the Obsidian app; setup only says how.
setup_obsidian() {
  local conf="$HOME/.config/dotfiles" local_list kind name dir vaults empty=""
  local base="${DOTFILES_GITHUB_CLONE_BASE:-git@github.com:}"
  local_list="$conf/obsidian"
  if [ ! -e "$local_list" ]; then
    if [ "$DRY_RUN" = false ]; then
      mkdir -p "$conf"
      cat > "$local_list" <<'LIST'
# Private Obsidian vaults on this Mac. Not in the dotfiles repo; read by
# machines/load.sh (dotfiles_obsidian_vaults) and setup.sh.
#   sync NAME          ~/src/obsidian/NAME, connected with Obsidian Sync
#   repo OWNER/REPO    a private vault repo, cloned to ~/src/github.com/OWNER/REPO
LIST
      chmod 600 "$local_list"
    fi
    log_info "Created $local_list: list this Mac's private vaults there"
  fi

  vaults="$(HOME="$HOME" DOTFILES_DIR="$DOTFILES_DIR" DOTFILES_MACHINE="${SETUP_MACHINE_NAME:-}" \
    bash -c '. "$DOTFILES_DIR/machines/load.sh" 2>/dev/null; dotfiles_obsidian_vaults')"
  if [ -z "$vaults" ]; then
    log_info "Obsidian: no vaults for this machine"
    return 0
  fi
  while read -r kind name dir; do
    case "$kind" in
      memory|sync)
        if [ ! -d "$dir" ]; then
          [ "$DRY_RUN" = false ] && mkdir -p "$dir"
          log_info "Obsidian: created $dir"
        fi
        if [ -z "$(find "$dir" -name '*.md' -not -path '*/.obsidian/*' 2>/dev/null | head -n 1)" ]; then
          empty="$empty $dir"
        else
          log_success "Obsidian: $dir has notes"
        fi ;;
      repo)
        if [ -d "$dir/.git" ]; then
          log_success "Obsidian: $dir already cloned"
        elif [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
          log_warn "Obsidian: $dir exists and is not a git clone; left alone"
        elif [ "$DRY_RUN" = true ]; then
          log_info "Obsidian: would clone $name into $dir"
        elif mkdir -p "${dir%/*}" && git clone -q "$base$name.git" "$dir"; then
          log_success "Obsidian: cloned $name into $dir"
        else
          log_warn "Obsidian: could not clone $name (check SSH keys or access); skipped"
        fi ;;
    esac
  done <<VAULTS
$vaults
VAULTS
  if [ -n "$empty" ]; then
    log_info "Obsidian Sync vaults with no notes yet:$empty"
    log_info "  Open each folder in Obsidian (Open folder as vault), then Settings → Sync →"
    log_info "  connect it to the remote vault. OBSIDIAN_VAULT_PATH is set once memory has notes."
  fi
  return 0
}

# Tools a machine's tags ask for (machines/tags), installed when missing.
#   mdbai  offline MongoDB AI, from the abuxton/mdbai Homebrew tap
#   grok   xAI Grok Build CLI, with xAI's installer
# Never runs `mdbai setup` (it downloads about 45 GB of models); prints it instead.
# A failed install warns and setup carries on.
setup_tools() {
  local tags grok_url="${DOTFILES_GROK_INSTALL_URL:-https://x.ai/cli/install.sh}"
  tags=" $(HOME="$HOME" DOTFILES_DIR="$DOTFILES_DIR" DOTFILES_MACHINE="${SETUP_MACHINE_NAME:-}" \
    bash -c '. "$DOTFILES_DIR/machines/load.sh" 2>/dev/null; printf "%s" "$DOTFILES_TAGS"') "

  case "$tags" in
    *" mdbai "*)
      if command -v mdbai >/dev/null 2>&1; then
        log_success "mdbai: already installed"
      elif ! command -v brew >/dev/null 2>&1; then
        log_warn "mdbai: Homebrew is missing; install it, then run setup.sh again"
      elif [ "$DRY_RUN" = true ]; then
        log_info "mdbai: would run brew tap abuxton/mdbai, brew trust abuxton/mdbai, brew install mdbai"
      elif brew tap abuxton/mdbai https://github.com/abuxton/mdbai \
          && brew trust abuxton/mdbai && brew install mdbai; then
        log_success "mdbai: installed. Next: mdbai setup (models and docs, about 45 GB)"
      else
        log_warn "mdbai: install failed; see the brew output above"
      fi ;;
  esac

  case "$tags" in
    *" grok "*)
      if command -v grok >/dev/null 2>&1 || [ -x "$HOME/.grok/bin/grok" ]; then
        log_success "grok: already installed"
      elif ! command -v curl >/dev/null 2>&1; then
        log_warn "grok: curl is missing; skipped"
      elif [ "$DRY_RUN" = true ]; then
        log_info "grok: would run curl -fsSL $grok_url | bash"
      elif curl -fsSL "$grok_url" | bash; then
        log_success "grok: installed in ~/.grok/bin. Next: grok login"
      else
        log_warn "grok: install failed; see the installer output above"
      fi ;;
  esac
  return 0
}

# Main setup
main() {
  parse_args "$@"

  if [ "$DRY_RUN" = true ]; then
    log_warn "[DRY RUN MODE] - No changes will be made"
    echo ""
  fi

  echo "🚀 Setting up macOS dotfiles from: $DOTFILES_DIR"
  echo ""

  # Step 1: Create required directories
  log_info "Creating required directories..."
  if [ "$DRY_RUN" = false ]; then
    mkdir -p "$HOME/.functions.d"
    mkdir -p "$HOME/.config"
  else
    log_warn "[DRY RUN] Would create: $HOME/.functions.d"
    log_warn "[DRY RUN] Would create: $HOME/.config"
  fi
  log_success "Directories created"
  echo ""

  # Step 2: Create .bash_secrets if it doesn't exist
  log_info "Setting up secrets file..."
  if [ ! -f "$HOME/.bash_secrets" ]; then
    if [ "$DRY_RUN" = false ]; then
      cp "$DOTFILES_DIR/.bash_secrets.template" "$HOME/.bash_secrets"
      chmod 600 "$HOME/.bash_secrets"
    else
      log_warn "[DRY RUN] Would copy template to: $HOME/.bash_secrets (600 perms)"
    fi
    log_success "Created .bash_secrets with secure permissions (600)"
  else
    # Verify permissions are secure
    current_perms=$(stat -f %A "$HOME/.bash_secrets" 2>/dev/null || echo "unknown")
    if [ "$current_perms" != "600" ]; then
      if [ "$DRY_RUN" = false ]; then
        chmod 600 "$HOME/.bash_secrets"
      else
        log_warn "[DRY RUN] Would fix permissions: $HOME/.bash_secrets → 600"
      fi
      log_warn "Fixed .bash_secrets permissions to 600"
    else
      log_info ".bash_secrets already exists with correct permissions"
    fi
  fi
  echo ""

  # Step 3: Create symlinks for main dotfiles
  log_info "Creating symlinks for dotfiles..."
  # Keep in sync with keep_links in bootstrap.sh, which stops its rsync from
  # replacing these symlinks with copies.
  files_to_link=(
    ".bash_profile"
    ".bashrc"
    ".zshrc"
    ".aliases"
    ".exports"
    ".path"
    ".gitconfig"
		".skillshub"
  )

  for file in "${files_to_link[@]}"; do
    if [ -e "$DOTFILES_DIR/$file" ]; then
      create_symlink "$DOTFILES_DIR/$file" "$HOME/$file"
    fi
  done
  log_success "Symlinks created"
  echo ""

  # Step 3a: Name this machine (profiles and git settings it gets)
  log_info "Setting up machine settings..."
  setup_machine || exit 1
  setup_obsidian
  setup_tools
  log_success "Machine settings ready"
  echo ""

  # Step 3b: Create convenience symlinks
  log_info "Creating convenience symlinks..."

  # Symlink to dotfiles project directory
  # create_symlink "$DOTFILES_DIR" "$HOME/.dotfiles"

  # SSH configuration: ~/.ssh is a local directory of links into the source
  # (see link_ssh_dir for why the directory itself is never a symlink)
  if [ -d "$DOTFILES_DIR/.ssh"  ]; then
    link_ssh_dir "$DOTFILES_DIR/.ssh"
  elif [ -d "$HOME/Dropbox/profile/dotfiles/ssh" ]; then
    link_ssh_dir "$HOME/Dropbox/profile/dotfiles/ssh"
		log_info "Linked ~/.ssh entries from Dropbox profile (fallback)"
  else
    log_warn ".ssh directory not found in dotfiles - skipping symlink"
  fi

  log_success "Convenience symlinks created"
  echo ""

  # Step 3c: Create symlinks for all .*_profile files
  log_info "Creating symlinks for context-specific profiles..."

  for profile_file in "$DOTFILES_DIR"/.*_profile; do
    if [ -f "$profile_file" ]; then
      profile_name=$(basename "$profile_file")
      target="$HOME/$profile_name"
      create_symlink "$profile_file" "$target"
    fi
  done

  log_success "Profile symlinks created"
  echo ""

  # Step 4: Copy function modules
  for func_file in "$DOTFILES_DIR/.functions.d"/*.sh; do
    if [ -f "$func_file" ]; then
      filename=$(basename "$func_file")
      target="$HOME/.functions.d/$filename"

      if [ -f "$target" ]; then
        if ! cmp -s "$func_file" "$target"; then
          if [ "$DRY_RUN" = false ]; then
            cp "$func_file" "$target"
          else
            log_warn "[DRY RUN] Would update: $filename"
          fi
          log_info "Updated function module: $filename"
        fi
      else
        if [ "$DRY_RUN" = false ]; then
          cp "$func_file" "$target"
        else
          log_warn "[DRY RUN] Would install: $filename"
        fi
        log_info "Installed function module: $filename"
      fi
    fi
  done
  log_success "Function modules installed"
  echo ""

  # Step 5: Validate basic setup
  log_info "Validating base setup..."
  if [ "$DRY_RUN" = true ]; then
    log_warn "[DRY RUN] Skipping validation (would check after actual setup)"
  elif [ -d "$HOME/.functions.d" ] && [ -f "$HOME/.bash_secrets" ]; then
    log_success "Setup validation passed"
  else
    log_error "Setup validation failed"
    return 1
  fi
  echo ""

  # Step 6: Optional Homebrew setup (initializes ~/.homebrew with git repo).
  # Strap runs this repository's Brewfile after script/setup returns, so the
  # Strap adapter passes --skip-brew to prevent duplicate prompts and installs.
  echo ""
  if [ "$SKIP_BREW" = true ]; then
    log_info "Skipping Homebrew setup (owned by Strap)"
  elif [ "$DRY_RUN" = true ]; then
    log_warn "[DRY RUN] Skipping Homebrew setup (would prompt for installation)"
  else
    read -p "Install Homebrew packages from Brewfile? (y/n) " -n 1 -r
    echo
  fi
  if [ "$SKIP_BREW" = false ] && [ "$DRY_RUN" = false ] && [[ $REPLY =~ ^[Yy]$ ]]; then
    if [ -f "$DOTFILES_DIR/brewfile-setup.sh" ]; then
      log_info "Setting up Homebrew packages..."
      # Source the brewfile setup script
      # shellcheck disable=SC1090
      source "$DOTFILES_DIR/brewfile-setup.sh"

      # Initialize BREW_HOME by cloning homebrew-brewfile repo
      log_info "Initializing Homebrew environment..."
      if brew_initialize_home; then
        log_success "Homebrew environment ready at: $BREW_HOME"
      else
        log_warn "Failed to initialize Homebrew environment - continuing with local setup"
      fi

      # Check/install Homebrew if needed
      if ! brew_is_installed; then
        log_info "Homebrew not yet installed"
        read -p "Install Homebrew now? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
          brew_install_homebrew silent
        else
          log_warn "Skipping Homebrew installation"
        fi
      fi

      # Install packages from Brewfile if Homebrew is available
      if brew_is_installed && [ -f "$BREWFILE" ]; then
        read -p "Install all packages from Brewfile? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
          brew_install_from_file || log_warn "Some packages failed to install"
        fi
      fi
    else
      log_warn "brewfile-setup.sh not found in $DOTFILES_DIR"
    fi
  else
    log_info "Skipping Homebrew setup"
  fi
  echo ""

  # Step 7: Run comprehensive validation
  if [ "$DRY_RUN" = false ] && [ -f "$DOTFILES_DIR/validate-dotfiles.sh" ]; then
    log_info "Running comprehensive validation..."
    bash "$DOTFILES_DIR/validate-dotfiles.sh" > /dev/null 2>&1 && log_success "Validation script passed" || log_warn "Validation script found issues - run: ./validate-dotfiles.sh"
  elif [ "$DRY_RUN" = true ]; then
    log_info "Validation would run: $DOTFILES_DIR/validate-dotfiles.sh"
  fi
  echo ""

  # Step 8: macOS Security Configuration
  # Configure Touch ID for sudo and check FileVault status.
  # These are idempotent checks - safe to run on every setup.
  echo ""
  log_info "macOS Security Configuration..."

  # Touch ID for sudo: configure /etc/pam.d/sudo_local (survives macOS updates)
  if ls /usr/lib/pam 2>/dev/null | grep -q "pam_tid.so"; then
    local PAM_FILE="/etc/pam.d/sudo_local"
    local PAM_HEADER="# sudo_local: local config file which survives system update and is included for sudo"
    local PAM_LINE="auth       sufficient     pam_tid.so"
    if [ "$DRY_RUN" = true ]; then
      log_warn "[DRY RUN] Would configure $PAM_FILE to use pam_tid.so for Touch ID sudo"
    elif sudo grep -q "pam_tid.so" "$PAM_FILE" 2>/dev/null; then
      log_success "Touch ID for sudo: already configured"
    else
      # Create sudo_local if it doesn't exist
      if [ ! -f "$PAM_FILE" ]; then
        echo "$PAM_HEADER" | sudo tee "$PAM_FILE" > /dev/null
      fi
      # Verify file starts with expected header before inserting
      if head -n1 "$PAM_FILE" | grep -q "sudo_local"; then
        sudo sed -i .bak -e "s|$PAM_HEADER|$PAM_HEADER\n$PAM_LINE|" "$PAM_FILE"
        sudo rm -f "${PAM_FILE}.bak"
        log_success "Touch ID for sudo: configured in $PAM_FILE"
      else
        log_warn "Touch ID for sudo: $PAM_FILE format unexpected - skipped"
      fi
    fi
  else
    log_info "Touch ID for sudo: pam_tid.so not available on this system"
  fi

  # FileVault check
  if fdesetup status 2>/dev/null | grep -qE "FileVault is (On|Off, but will be enabled after the next restart)"; then
    log_success "FileVault: enabled"
  else
    log_warn "FileVault is not enabled. Enable with: sudo fdesetup enable -user \"$USER\""
  fi
  echo ""

  if [ "$DRY_RUN" = true ]; then
    echo -e "${YELLOW}⚠  DRY RUN COMPLETE${NC}"
    echo ""
    echo "To perform the actual setup, run:"
    echo "  bash setup.sh"
  else
    echo -e "${GREEN}✅ Setup complete!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Edit ~/.bash_secrets with your credentials"
    echo "  2. Source your shell: exec zsh (or bash)"
    echo "  3. Verify setup: ./validate-dotfiles.sh"
    [ -f "$DOTFILES_DIR/brewfile-setup.sh" ] && echo "  4. Manage packages: brewfile-setup.sh help"
  fi
  echo ""
}

# Run main setup (SETUP_SH_NO_MAIN=1 loads the functions only, for tests;
# a plain `source setup.sh` still runs setup)
if [ "${SETUP_SH_NO_MAIN:-}" != 1 ]; then
  main "$@"
fi
# Setup prerequisites for dotfiles installation

set -e

echo "Setting up dotfiles environment..."

# Ensure zsh is available
if ! command -v zsh &>/dev/null; then
    if command -v apt-get &>/dev/null; then
        sudo apt-get update -qq && sudo apt-get install -y zsh
    elif command -v brew &>/dev/null; then
        brew install zsh
    else
        echo "Cannot install zsh: no supported package manager found" >&2
        exit 1
    fi
    echo "zsh installed: $(zsh --version)"
else
    echo "zsh already available: $(zsh --version)"
fi

echo "Setup complete"
