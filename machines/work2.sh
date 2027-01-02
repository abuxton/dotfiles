# shellcheck shell=bash disable=SC2034 # read by machines/load.sh
# New work Mac (hostname not known yet; name it with setup.sh --machine work2).
# Starts from the defaults plus the MongoDB oh-my-zsh plugins and mdbai.
DOTFILES_TAGS="$DOTFILES_TAGS mongodb mdbai"
# Agents
DOTFILES_TAGS="$DOTFILES_TAGS claude copilot"
DOTFILES_OBSIDIAN_MEMORY="memory"
DOTFILES_CLAUDE_PROFILE="work"
