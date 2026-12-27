#!/usr/bin/env bash
# ============================================================================
# deploy-agents.sh - Agent Configuration & Global Skills Deployment
# ============================================================================
#
# PURPOSE:
#   Deploy AI agent configurations and the device-wide (global) skill set to
#   the home directory. Run AFTER bootstrap.sh and setup.sh.
#
# USAGE:
#   bash deploy-agents.sh                      # Interactive deployment
#   bash deploy-agents.sh --dry-run            # Preview changes without applying
#   bash deploy-agents.sh --force              # Deploy without confirmation
#   bash deploy-agents.sh --skip-skills        # Don't run `npx skills install`
#   bash deploy-agents.sh --skills-agent <a>   # Link skills to agent <a> (repeatable;
#                                              #   default: claude-code)
#   bash deploy-agents.sh --enable-zsh-plugins # Also update ~/.zshrc plugins array
#   bash deploy-agents.sh --help               # Show help
#
# RELATIONSHIP WITH bootstrap.sh AND setup.sh:
#     1. bash bootstrap.sh        ← git pull, rsync, oh-my-zsh, npm globals
#     2. bash setup.sh            ← symlinks, profiles, directories
#     3. bash deploy-agents.sh    ← agent configs, global skills, plugins
#
# GLOBAL SKILLS MODEL:
#   agents/skills-lock.json is the device's global skills lock. It is a
#   `skills` CLI (https://github.com/vercel-labs/skills) project lock, and
#   $HOME is treated as the "project":
#
#     ~/skills-lock.json  →  <dotfiles>/agents/skills-lock.json   (symlink)
#
#   `cd ~ && npx skills install` then restores every locked skill into
#   ~/.agents/skills/ (the canonical, agent-agnostic location used by Codex,
#   Copilot, OpenCode, Cursor, Gemini CLI, ...) and symlinks each one into
#   ~/.claude/skills/ for Claude Code.
#
#   To add a global skill, run from $HOME:  cd ~ && npx skills add <source>
#   The CLI writes through the symlink, so the repo lock is updated; commit it.
#
# RESPONSIBILITIES:
#   1. ~/.agents and ~/.claude stay real directories (they hold per-device
#      state: installed skills, sessions, history, plugins). Each repo-managed
#      item inside agents/.agents and agents/.claude is symlinked into them.
#   2. Other agent config dirs (.github, .opencode, optional .bob) are
#      symlinked whole: ~/.<dir> → agents/.<dir>
#   3. ~/AGENTS.md → agents/AGENTS.md
#   4. ~/skills-lock.json → agents/skills-lock.json, then `npx skills install`
#   5. Oh My Zsh AI CLI plugins (claude, codex, gemini)
#
# MACHINE TAGS (machines/tags): only tagged agents are deployed. claude →
#   ~/.claude and its plugin, copilot → ~/.github, opencode → ~/.opencode,
#   bob → ~/.bob, codex and gemini → their plugins. DOTFILES_CLAUDE_PROFILE
#   (home/work) lays agents/claude-profiles/<profile>/ over agents/.claude.
#   6. Validation and summary
#
# ============================================================================

set -euo pipefail

# ============================================================================
# Configuration
# ============================================================================

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
DOTFILES_DIR="${SCRIPT_DIR}"
AGENTS_DIR="${DOTFILES_DIR}/agents"
SKILLS_LOCK_FILE="skills-lock.json"
AI_ZSH_PLUGIN_REPO_URL="https://github.com/abuxton/ohmyzsh-ai-cli-plugins.git"
AI_ZSH_PLUGIN_CACHE_DIR="${HOME}/.cache/ohmyzsh-ai-cli-plugins"
OH_MY_ZSH_CUSTOM_PLUGINS_DIR="${HOME}/.oh-my-zsh/custom/plugins"
AI_ZSH_PLUGIN_NAMES=("claude" "codex" "gemini")

# Directories that hold per-device state: kept as real dirs in $HOME, with
# repo-managed items linked inside them.
MERGE_AGENT_DIRS=(".agents" ".claude")
# Directories symlinked whole. Missing ones are skipped (.bob is gitignored).
LINK_AGENT_DIRS=(".bob" ".github" ".opencode")
# Items inside merge dirs that are never linked: device-local state, or files
# owned by the skills CLI.
MERGE_EXCLUDES=("skills" ".skill-lock.json" "cache" "backups")

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Flags
DRY_RUN=false
FORCE=false
VERBOSE=false
ENABLE_ZSH_PLUGINS=false
SKIP_SKILLS=false
SKILLS_AGENTS=()

# Counters
SYMLINKS_CREATED=0
SYMLINKS_SKIPPED=0
SYMLINKS_UPDATED=0
SYMLINKS_PRUNED=0
ERRORS=0
ZSH_PLUGINS_READY=0
ZSH_PLUGINS_SKIPPED=0
ZSH_PLUGINS_ENABLED=0
ZSH_PLUGINS_ENABLE_SKIPPED=0
SKILLS_STATUS="not run"

# ============================================================================
# Functions
# ============================================================================

log() {
    echo -e "${BLUE}[agents]${NC} $*"
}

success() {
    echo -e "${GREEN}✓${NC} $*"
}

warning() {
    echo -e "${YELLOW}⚠${NC} $*"
}

error() {
    echo -e "${RED}✗${NC} $*"
    ERRORS=$((ERRORS + 1))
}

log_verbose() {
    if [[ "$VERBOSE" == true ]]; then
        echo -e "${BLUE}   ${NC} $*"
    fi
}

is_excluded() {
    local name="$1" ex
    for ex in "${MERGE_EXCLUDES[@]}"; do
        [[ "$name" == "$ex" ]] && return 0
    done
    return 1
}

# Create symlink with backup and idempotency
create_symlink() {
    local source="$1"
    local target="$2"
    local name="$3"

    if [[ ! -e "$source" ]]; then
        error "Source does not exist: $source"
        return 1
    fi

    if [[ -L "$target" ]]; then
        local current_target
        current_target=$(readlink "$target")
        if [[ "$current_target" == "$source" ]]; then
            log_verbose "Symlink already correct: $name"
            SYMLINKS_SKIPPED=$((SYMLINKS_SKIPPED + 1))
        else
            log_verbose "Updating symlink: $name ($current_target → $source)"
            if [[ "$DRY_RUN" != true ]]; then
                rm "$target"
                ln -s "$source" "$target"
            fi
            SYMLINKS_UPDATED=$((SYMLINKS_UPDATED + 1))
        fi
    elif [[ -e "$target" ]]; then
        local backup_dir="${HOME}/.dotfiles.backup"
        local backup_path
        backup_path="${backup_dir}/$(basename "$target").$(date +%s).bak"
        warning "Target exists and is not a symlink, backing up: $target → $backup_path"
        # Tools that save by writing a new file and renaming it (e.g. plugin
        # or hook installers editing ~/.claude/settings.json) replace the
        # symlink with a regular file. Its edits then exist only in $HOME
        # and would be set aside in the backup without anyone noticing.
        if [[ -f "$target" && -f "$source" ]] && ! cmp -s "$target" "$source"; then
            local changed_copy="$backup_path"
            [[ "$DRY_RUN" == true ]] && changed_copy="$target"
            warning "  $name has changes that are not in the repo. Merge them into the repo copy:"
            warning "    diff \"$source\" \"$changed_copy\""
        fi
        if [[ "$DRY_RUN" != true ]]; then
            mkdir -p "$backup_dir"
            mv "$target" "$backup_path"
            ln -s "$source" "$target"
        fi
        SYMLINKS_CREATED=$((SYMLINKS_CREATED + 1))
    else
        log_verbose "Creating symlink: $name"
        if [[ "$DRY_RUN" != true ]]; then
            mkdir -p "$(dirname "$target")"
            ln -s "$source" "$target"
        fi
        SYMLINKS_CREATED=$((SYMLINKS_CREATED + 1))
    fi
    return 0
}

# Ensure ~/<dir> is a real directory. Earlier versions of this script made
# ~/.agents and ~/.claude whole-dir symlinks into the repo; undo that.
ensure_real_dir() {
    local target="$1"
    if [[ -L "$target" ]]; then
        warning "Replacing whole-dir symlink with a real directory: $target → $(readlink "$target")"
        if [[ "$DRY_RUN" != true ]]; then
            rm "$target"
            mkdir -p "$target"
        fi
    elif [[ ! -d "$target" ]]; then
        log_verbose "Creating directory: $target"
        [[ "$DRY_RUN" != true ]] && mkdir -p "$target"
    fi
    return 0
}

# Print "<name> <source>" for every repo-managed item of agents/<dir>. For
# .claude, items in agents/claude-profiles/<DOTFILES_CLAUDE_PROFILE>/ replace
# the shared item of the same name, and add to it.
merge_items() {
    local dir="$1" item name overlay=""
    if [[ "$dir" == ".claude" && -n "${DOTFILES_CLAUDE_PROFILE:-}" ]]; then
        overlay="${AGENTS_DIR}/claude-profiles/${DOTFILES_CLAUDE_PROFILE}"
        [[ -d "$overlay" ]] || overlay=""
    fi
    shopt -s dotglob nullglob
    for item in "${AGENTS_DIR}/${dir}"/*; do
        name="$(basename "$item")"
        is_excluded "$name" && continue
        [[ -n "$overlay" && -e "${overlay}/${name}" ]] && continue
        printf '%s\t%s\n' "$name" "$item"
    done
    if [[ -n "$overlay" ]]; then
        for item in "$overlay"/*; do
            name="$(basename "$item")"
            is_excluded "$name" || [[ "$name" == README.md ]] && continue
            printf '%s\t%s\n' "$name" "$item"
        done
    fi
    shopt -u dotglob nullglob
}

# Link every repo-managed item of agents/<dir> into ~/<dir>
merge_link_dir() {
    local dir="$1" name src
    ensure_real_dir "${HOME}/${dir}"
    while IFS=$'\t' read -r name src; do
        create_symlink "$src" "${HOME}/${dir}/${name}" "${dir}/${name}" || true
    done < <(merge_items "$dir")
}

# List "<target> ← <source>" for what merge_link_dir manages in <dir>
merge_link_targets() {
    local dir="$1" name src
    while IFS=$'\t' read -r name src; do
        echo "${HOME}/${dir}/${name} ← ${src}"
    done < <(merge_items "$dir")
}

validate_symlink() {
    local target="$1"
    local name="$2"

    if [[ ! -L "$target" ]]; then
        error "Not a symlink: $target ($name)"
        return 1
    fi
    if [[ ! -e "$target" ]]; then
        error "Symlink target does not exist: $target → $(readlink "$target")"
        return 1
    fi
    success "Verified: $name"
    return 0
}

# Remove broken symlinks in $HOME that point into agents/ (left behind when an
# item is deleted from the repo, e.g. the old prompts/ and commands/ folders).
prune_stale_links() {
    local link dir
    local candidates=()

    shopt -s dotglob nullglob
    for dir in ${MERGE_AGENT_DIRS[@]+"${MERGE_AGENT_DIRS[@]}"}; do
        [[ -d "${HOME}/${dir}" && ! -L "${HOME}/${dir}" ]] && candidates+=("${HOME}/${dir}"/*)
    done
    shopt -u dotglob nullglob
    for dir in ${LINK_AGENT_DIRS[@]+"${LINK_AGENT_DIRS[@]}"}; do
        candidates+=("${HOME}/${dir}")
    done

    for link in ${candidates[@]+"${candidates[@]}"}; do
        [[ -L "$link" && ! -e "$link" ]] || continue
        [[ "$(readlink "$link")" == "${AGENTS_DIR}/"* ]] || continue
        log_verbose "Removing stale symlink: $link → $(readlink "$link")"
        [[ "$DRY_RUN" != true ]] && rm "$link"
        SYMLINKS_PRUNED=$((SYMLINKS_PRUNED + 1))
    done
    return 0
}

# Restore global skills from ~/skills-lock.json with the skills CLI
install_global_skills() {
    local agent_args=() a

    if [[ "$SKIP_SKILLS" == true ]]; then
        log "Skipping skills install (--skip-skills)"
        SKILLS_STATUS="skipped (--skip-skills)"
        return 0
    fi

    if ! command -v npx >/dev/null 2>&1; then
        warning "npx not found; skipping skills install. Install Node.js 22.20+ and re-run."
        SKILLS_STATUS="skipped (npx not found)"
        return 0
    fi

    for a in "${SKILLS_AGENTS[@]}"; do
        agent_args+=(--agent "$a")
    done

    log ""
    log "Installing global skills from ~/${SKILLS_LOCK_FILE} (agents: ${SKILLS_AGENTS[*]})..."

    if [[ "$DRY_RUN" == true ]]; then
        log_verbose "Would run: (cd ~ && npx -y skills install --no-frozen-lockfile ${agent_args[*]})"
        SKILLS_STATUS="dry run"
        return 0
    fi

    # Run from $HOME so the CLI uses ~/skills-lock.json (→ repo lock) and
    # installs to ~/.agents/skills, linking into ~/.claude/skills.
    # --no-frozen-lockfile lets it record content hashes for new entries.
    if (cd "$HOME" && npx -y skills install --no-frozen-lockfile "${agent_args[@]}"); then
        success "Global skills installed"
        SKILLS_STATUS="installed"
    else
        error "npx skills install failed"
        SKILLS_STATUS="failed"
        return 1
    fi
}

zshrc_has_plugin() {
    local plugin="$1"
    local zshrc_file="${HOME}/.zshrc"

    if [[ ! -f "$zshrc_file" && ! -L "$zshrc_file" ]]; then
        return 1
    fi
    if grep -q "^[[:space:]]*${plugin}[[:space:]]*$" "$zshrc_file"; then
        return 0
    fi
    if grep -q "^plugins=(.*${plugin}.*)" "$zshrc_file"; then
        return 0
    fi
    return 1
}

deploy_ohmyzsh_ai_plugins() {
    local repo_url="$AI_ZSH_PLUGIN_REPO_URL"
    local cache_dir="$AI_ZSH_PLUGIN_CACHE_DIR"
    local plugin_root="$OH_MY_ZSH_CUSTOM_PLUGINS_DIR"
    local plugin source target

    if [[ ! -d "${HOME}/.oh-my-zsh" ]]; then
        warning "oh-my-zsh not found at ${HOME}/.oh-my-zsh; skipping AI CLI plugin deployment"
        ZSH_PLUGINS_SKIPPED=$((ZSH_PLUGINS_SKIPPED + ${#AI_ZSH_PLUGIN_NAMES[@]}))
        return 0
    fi

    if ! command -v git >/dev/null 2>&1; then
        warning "git command not found; skipping AI CLI plugin deployment"
        ZSH_PLUGINS_SKIPPED=$((ZSH_PLUGINS_SKIPPED + ${#AI_ZSH_PLUGIN_NAMES[@]}))
        return 0
    fi

    log ""
    log "Deploying Oh My Zsh AI CLI plugins..."

    if [[ "$DRY_RUN" == true ]]; then
        log_verbose "Would sync plugin repo: ${repo_url} -> ${cache_dir}"
        for plugin in ${AI_ZSH_PLUGIN_NAMES[@]+"${AI_ZSH_PLUGIN_NAMES[@]}"}; do
            log_verbose "Would create symlink: ${plugin_root}/${plugin} -> ${cache_dir}/${plugin}"
        done
        return 0
    fi

    if [[ -d "${cache_dir}/.git" ]]; then
        log_verbose "Updating cached plugin repository: ${cache_dir}"
        if ! git -C "$cache_dir" pull --ff-only >/dev/null 2>&1; then
            warning "Failed to update ${cache_dir}; keeping existing local copy"
        fi
    else
        log_verbose "Cloning plugin repository: ${repo_url}"
        mkdir -p "$(dirname "$cache_dir")"
        if ! git clone "$repo_url" "$cache_dir" >/dev/null 2>&1; then
            error "Failed to clone plugin repository: ${repo_url}"
            ZSH_PLUGINS_SKIPPED=$((ZSH_PLUGINS_SKIPPED + ${#AI_ZSH_PLUGIN_NAMES[@]}))
            return 1
        fi
    fi

    mkdir -p "$plugin_root"

    for plugin in ${AI_ZSH_PLUGIN_NAMES[@]+"${AI_ZSH_PLUGIN_NAMES[@]}"}; do
        source="${cache_dir}/${plugin}"
        target="${plugin_root}/${plugin}"

        if [[ ! -d "$source" ]]; then
            warning "Plugin source not found: $source"
            ZSH_PLUGINS_SKIPPED=$((ZSH_PLUGINS_SKIPPED + 1))
            continue
        fi

        if create_symlink "$source" "$target" "oh-my-zsh plugin: ${plugin}"; then
            ZSH_PLUGINS_READY=$((ZSH_PLUGINS_READY + 1))
            if ! zshrc_has_plugin "$plugin"; then
                warning "Plugin '${plugin}' is deployed but not enabled in ~/.zshrc plugins array"
            fi
        else
            ZSH_PLUGINS_SKIPPED=$((ZSH_PLUGINS_SKIPPED + 1))
        fi
    done
}

enable_ohmyzsh_plugins_in_zshrc() {
    local zshrc_file="${HOME}/.zshrc"
    local plugin temp_file

    if [[ "$ENABLE_ZSH_PLUGINS" != true ]]; then
        return 0
    fi

    log ""
    log "Updating ~/.zshrc plugins array..."

    if [[ ! -f "$zshrc_file" && ! -L "$zshrc_file" ]]; then
        warning "~/.zshrc not found; cannot enable plugins automatically"
        ZSH_PLUGINS_ENABLE_SKIPPED=$((ZSH_PLUGINS_ENABLE_SKIPPED + ${#AI_ZSH_PLUGIN_NAMES[@]}))
        return 0
    fi

    if ! grep -q "^plugins=(" "$zshrc_file"; then
        warning "No plugins=(...) block found in ~/.zshrc; please add plugins manually"
        ZSH_PLUGINS_ENABLE_SKIPPED=$((ZSH_PLUGINS_ENABLE_SKIPPED + ${#AI_ZSH_PLUGIN_NAMES[@]}))
        return 0
    fi

    for plugin in ${AI_ZSH_PLUGIN_NAMES[@]+"${AI_ZSH_PLUGIN_NAMES[@]}"}; do
        if zshrc_has_plugin "$plugin"; then
            log_verbose "~/.zshrc already contains plugin: ${plugin}"
            ZSH_PLUGINS_ENABLE_SKIPPED=$((ZSH_PLUGINS_ENABLE_SKIPPED + 1))
            continue
        fi

        if [[ "$DRY_RUN" == true ]]; then
            log_verbose "Would add '${plugin}' to ~/.zshrc plugins array"
            ZSH_PLUGINS_ENABLED=$((ZSH_PLUGINS_ENABLED + 1))
            continue
        fi

        temp_file=$(mktemp)

        # Single-line plugins=(git brew ...)
        if grep -q "^plugins=(.*)" "$zshrc_file"; then
            sed "s/^plugins=(\(.*\))/plugins=(\1 ${plugin})/" "$zshrc_file" > "$temp_file"
        else
            # Multi-line plugins=( ... )
            awk -v plugin="$plugin" '
                /^plugins=\(/ { in_plugins=1 }
                in_plugins && /^\)/ {
                    print "  " plugin
                    in_plugins=0
                }
                { print }
            ' "$zshrc_file" > "$temp_file"
        fi

        cat "$temp_file" > "$zshrc_file"
        rm -f "$temp_file"
        success "Enabled plugin in ~/.zshrc: ${plugin}"
        ZSH_PLUGINS_ENABLED=$((ZSH_PLUGINS_ENABLED + 1))
    done
}

show_help() {
    cat << EOF
deploy-agents.sh - Deploy agent configurations and global skills

USAGE:
  bash deploy-agents.sh [OPTIONS]

OPTIONS:
  --dry-run               Preview changes without applying
  --force, -f             Deploy without confirmation
  --skip-skills           Don't run 'npx skills install'
  --skills-agent <name>   Link skills into this agent (repeatable, default: claude-code)
  --enable-zsh-plugins    Add claude/codex/gemini to ~/.zshrc plugins array
  -v, --verbose           Show detailed output
  -h, --help              Show this help message

DEPLOYS:
  ~/skills-lock.json  → agents/skills-lock.json   (global skills lock)
  ~/.agents/<item>    → agents/.agents/<item>     (per item; ~/.agents stays a real dir)
  ~/.claude/<item>    → agents/.claude/<item>     (per item; ~/.claude stays a real dir)
  ~/.github, ~/.opencode, ~/.bob (if present)    → agents/<dir>
  ~/AGENTS.md         → agents/AGENTS.md

  Then: cd ~ && npx skills install
    → skills in ~/.agents/skills/, linked into ~/.claude/skills/

ADDING A GLOBAL SKILL:
  cd ~ && npx skills add <owner/repo> --skill <name>
  The repo's agents/skills-lock.json is updated through the symlink; commit it.

EOF
}

# ============================================================================
# Main Script
# ============================================================================

while [[ $# -gt 0 ]]; do
    case $1 in
        --dry-run)
            DRY_RUN=true
            VERBOSE=true
            shift
            ;;
        --force|-f)
            FORCE=true
            shift
            ;;
        --skip-skills)
            SKIP_SKILLS=true
            shift
            ;;
        --skills-agent)
            [[ $# -ge 2 ]] || { error "--skills-agent requires a value"; exit 1; }
            SKILLS_AGENTS+=("$2")
            shift 2
            ;;
        --enable-zsh-plugins)
            ENABLE_ZSH_PLUGINS=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

[[ ${#SKILLS_AGENTS[@]} -eq 0 ]] && SKILLS_AGENTS=("claude-code")

# ============================================================================
# Machine tags: deploy only the agents this Mac opts in to (machines/tags)
# ============================================================================

# Agent config dir or plugin → the tag that turns it on
agent_tag() {
    case "$1" in
        .claude|claude) echo claude ;;
        .github) echo copilot ;;
        .opencode) echo opencode ;;
        .bob) echo bob ;;
        codex) echo codex ;;
        gemini) echo gemini ;;
        *) echo "" ;;
    esac
}
if [[ -r "${DOTFILES_DIR}/machines/load.sh" ]]; then
    # shellcheck source=machines/load.sh
    . "${DOTFILES_DIR}/machines/load.sh"
else
    error "machines/load.sh not found in ${DOTFILES_DIR}"
    exit 1
fi
agent_wanted() {
    local tag
    tag="$(agent_tag "$1")"
    [[ -z "$tag" ]] || dotfiles_has "$tag"
}
filter_agents() { # <name>... → the ones this machine wants
    local item
    for item in "$@"; do agent_wanted "$item" && echo "$item"; done
    return 0
}
UNTAGGED_AGENTS=()
for item in ${MERGE_AGENT_DIRS[@]+"${MERGE_AGENT_DIRS[@]}"} ${LINK_AGENT_DIRS[@]+"${LINK_AGENT_DIRS[@]}"} ${AI_ZSH_PLUGIN_NAMES[@]+"${AI_ZSH_PLUGIN_NAMES[@]}"}; do
    agent_wanted "$item" || UNTAGGED_AGENTS+=("$item")
done
# shellcheck disable=SC2207 # names have no spaces
MERGE_AGENT_DIRS=($(filter_agents ${MERGE_AGENT_DIRS[@]+"${MERGE_AGENT_DIRS[@]}"}))
# shellcheck disable=SC2207
LINK_AGENT_DIRS=($(filter_agents ${LINK_AGENT_DIRS[@]+"${LINK_AGENT_DIRS[@]}"}))
# shellcheck disable=SC2207
AI_ZSH_PLUGIN_NAMES=($(filter_agents ${AI_ZSH_PLUGIN_NAMES[@]+"${AI_ZSH_PLUGIN_NAMES[@]}"}))

# ============================================================================
# Validation
# ============================================================================

log "Agent Configuration Deployment"
log "=============================="

[[ -d "$AGENTS_DIR" ]] || { error "Agents directory not found: $AGENTS_DIR"; exit 1; }
[[ -f "$AGENTS_DIR/AGENTS.md" ]] || { error "AGENTS.md not found: $AGENTS_DIR/AGENTS.md"; exit 1; }
[[ -f "$AGENTS_DIR/$SKILLS_LOCK_FILE" ]] || { error "Skills lock not found: $AGENTS_DIR/$SKILLS_LOCK_FILE"; exit 1; }

if command -v jq >/dev/null 2>&1 && ! jq -e '.skills | type == "object"' "$AGENTS_DIR/$SKILLS_LOCK_FILE" >/dev/null 2>&1; then
    error "Invalid skills lock (no .skills object): $AGENTS_DIR/$SKILLS_LOCK_FILE"
    exit 1
fi

declare -a PRESENT_MERGE_DIRS=()
for dir in ${MERGE_AGENT_DIRS[@]+"${MERGE_AGENT_DIRS[@]}"}; do
    if [[ -d "$AGENTS_DIR/$dir" ]]; then
        PRESENT_MERGE_DIRS+=("$dir")
    else
        warning "Agent directory not found, skipping: $AGENTS_DIR/$dir"
    fi
done

declare -a PRESENT_LINK_DIRS=()
for dir in ${LINK_AGENT_DIRS[@]+"${LINK_AGENT_DIRS[@]}"}; do
    if [[ -d "$AGENTS_DIR/$dir" ]]; then
        PRESENT_LINK_DIRS+=("$dir")
    else
        log_verbose "Optional agent directory not present, skipping: $AGENTS_DIR/$dir"
    fi
done

# ============================================================================
# Preview Deployment Plan
# ============================================================================

echo ""
log "Deployment Plan:"
log "================="
echo "  - ${HOME}/${SKILLS_LOCK_FILE} ← ${AGENTS_DIR}/${SKILLS_LOCK_FILE}"
for dir in ${PRESENT_MERGE_DIRS[@]+"${PRESENT_MERGE_DIRS[@]}"}; do
    while IFS= read -r line; do
        echo "  - ${line}"
    done < <(merge_link_targets "$dir")
done
for dir in ${PRESENT_LINK_DIRS[@]+"${PRESENT_LINK_DIRS[@]}"}; do
    echo "  - ${HOME}/${dir} ← ${AGENTS_DIR}/${dir}"
done
echo "  - ${HOME}/AGENTS.md ← ${AGENTS_DIR}/AGENTS.md"
echo ""

if command -v jq >/dev/null 2>&1; then
    log "Global skills in lock: $(jq '.skills | length' "$AGENTS_DIR/$SKILLS_LOCK_FILE")"
fi
if [[ "$SKIP_SKILLS" == true ]]; then
    echo "  • skills install: skipped"
else
    echo "  • cd ~ && npx skills install (agents: ${SKILLS_AGENTS[*]})"
    echo "      → ~/.agents/skills/, linked into ~/.claude/skills/"
fi
_tags="$(echo ${DOTFILES_TAGS:-})"  # unquoted: squeeze spaces
echo "  • machine: ${DOTFILES_MACHINE_NAME} (tags: ${_tags:-none}; Claude profile: ${DOTFILES_CLAUDE_PROFILE:-none})"
if [[ ${#UNTAGGED_AGENTS[@]} -gt 0 ]]; then
    echo "  • not deployed (no tag): ${UNTAGGED_AGENTS[*]}"
fi
if [[ ${#AI_ZSH_PLUGIN_NAMES[@]} -gt 0 ]]; then
    echo "  • ~/.oh-my-zsh/custom/plugins/{$(IFS=,; echo "${AI_ZSH_PLUGIN_NAMES[*]}")}/ from ${AI_ZSH_PLUGIN_REPO_URL}"
fi
if [[ "$ENABLE_ZSH_PLUGINS" == true ]]; then
    echo "  • ~/.zshrc plugins array updated for: ${AI_ZSH_PLUGIN_NAMES[*]}"
fi
echo ""

# ============================================================================
# Confirmation
# ============================================================================

if [[ "$DRY_RUN" == true ]]; then
    log "${YELLOW}DRY RUN MODE${NC} - No changes will be applied."
elif [[ "$FORCE" != true ]]; then
    read -p "Continue with deployment? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log "Deployment cancelled."
        exit 0
    fi
else
    log "Force mode: Skipping confirmation prompt."
fi

# ============================================================================
# Deploy
# ============================================================================

log ""
log "Linking global skills lock..."
create_symlink "${AGENTS_DIR}/${SKILLS_LOCK_FILE}" "${HOME}/${SKILLS_LOCK_FILE}" "$SKILLS_LOCK_FILE" || true

log ""
log "Linking agent configuration..."
prune_stale_links
for dir in ${PRESENT_MERGE_DIRS[@]+"${PRESENT_MERGE_DIRS[@]}"}; do
    log_verbose "Processing (per item): $dir"
    merge_link_dir "$dir"
done
for dir in ${PRESENT_LINK_DIRS[@]+"${PRESENT_LINK_DIRS[@]}"}; do
    log_verbose "Processing (whole dir): $dir"
    create_symlink "${AGENTS_DIR}/${dir}" "${HOME}/${dir}" "$dir" || true
done
create_symlink "${AGENTS_DIR}/AGENTS.md" "${HOME}/AGENTS.md" "AGENTS.md" || true

install_global_skills || true

deploy_ohmyzsh_ai_plugins || true
enable_ohmyzsh_plugins_in_zshrc || true

# ============================================================================
# Validation
# ============================================================================

if [[ "$DRY_RUN" != true ]]; then
    log ""
    log "Validating deployment..."

    validate_symlink "${HOME}/${SKILLS_LOCK_FILE}" "$SKILLS_LOCK_FILE" || true
    for dir in ${PRESENT_MERGE_DIRS[@]+"${PRESENT_MERGE_DIRS[@]}"}; do
        while IFS=$'\t' read -r name src; do
            validate_symlink "${HOME}/${dir}/${name}" "${dir}/${name}" || continue
            if [[ "$(readlink "${HOME}/${dir}/${name}")" != "$src" ]]; then
                error "Links elsewhere: ~/${dir}/${name} → $(readlink "${HOME}/${dir}/${name}") (expected ${src})"
            fi
        done < <(merge_items "$dir")
    done
    for dir in ${PRESENT_LINK_DIRS[@]+"${PRESENT_LINK_DIRS[@]}"}; do
        validate_symlink "${HOME}/${dir}" "$dir" || true
    done
    validate_symlink "${HOME}/AGENTS.md" "AGENTS.md" || true

    if [[ "$SKILLS_STATUS" == "installed" ]] && command -v jq >/dev/null 2>&1; then
        missing=0
        while IFS= read -r skill; do
            if [[ ! -f "${HOME}/.agents/skills/${skill}/SKILL.md" ]]; then
                warning "Locked skill not installed: ${skill}"
                missing=$((missing + 1))
            fi
        done < <(jq -r '.skills | keys[]' "${HOME}/${SKILLS_LOCK_FILE}")
        if [[ $missing -eq 0 ]]; then
            success "Verified: all locked skills present in ~/.agents/skills"
        fi
    fi

    if [[ -d "${HOME}/.oh-my-zsh" ]]; then
        for plugin in ${AI_ZSH_PLUGIN_NAMES[@]+"${AI_ZSH_PLUGIN_NAMES[@]}"}; do
            target="${OH_MY_ZSH_CUSTOM_PLUGINS_DIR}/${plugin}"
            if [[ -e "$target" || -L "$target" ]]; then
                validate_symlink "$target" "oh-my-zsh plugin: ${plugin}" || true
            fi
        done
    fi
fi

# ============================================================================
# Summary
# ============================================================================

log ""
log "Deployment Summary"
log "=================="
log "Symlinks created:    $SYMLINKS_CREATED"
log "Symlinks unchanged:  $SYMLINKS_SKIPPED"
log "Symlinks updated:    $SYMLINKS_UPDATED"
log "Stale links pruned:  $SYMLINKS_PRUNED"
log "Skills install:      $SKILLS_STATUS"
log "Oh My Zsh AI plugins ready/skipped: ${ZSH_PLUGINS_READY}/${ZSH_PLUGINS_SKIPPED}"
if [[ "$ENABLE_ZSH_PLUGINS" == true ]]; then
    log "Oh My Zsh plugins enabled/skipped in ~/.zshrc: ${ZSH_PLUGINS_ENABLED}/${ZSH_PLUGINS_ENABLE_SKIPPED}"
fi

if [[ $ERRORS -gt 0 ]]; then
    error "Errors encountered:  $ERRORS"
    exit 1
fi

log ""
if [[ "$DRY_RUN" == true ]]; then
    success "Dry run complete. No changes were applied."
    log "Run 'bash deploy-agents.sh' to apply, or add --force to skip confirmation."
else
    success "Agent configurations deployed."
    log "Add a global skill:  cd ~ && npx skills add <owner/repo> --skill <name>"
    log "Then commit:         ${AGENTS_DIR}/${SKILLS_LOCK_FILE}"
fi

exit 0
