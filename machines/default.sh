# shellcheck shell=bash disable=SC2034 # read by machines/load.sh
# Settings every machine starts from: everyday profiles only, nothing opted in.
# machines/<name>.sh is loaded after this and adds to it, e.g.
#   DOTFILES_TAGS="$DOTFILES_TAGS openai"
#   DOTFILES_TAGS  what the machine opts in to; every tag is in machines/tags
#   DOTFILES_SKIP  everyday profiles not loaded (names without . and _profile)
# A machine with no name, or no matching file, gets only these.
DOTFILES_TAGS=""
DOTFILES_SKIP=""
DOTFILES_AWS_PROFILE=""   # AWS_PROFILE default (.aws_profile); empty: the CLI's [default]
DOTFILES_CLAUDE_PROFILE="" # home or work: agents/claude-profiles/<name>/ over agents/.claude
