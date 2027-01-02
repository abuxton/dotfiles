# shellcheck shell=bash disable=SC2016,SC1090 # '$DOTFILES_MACHINE' is a label; sourced paths vary
# Per-machine dotfiles: which profiles, and which parts of profiles, load here.
# Sourced early by .zshrc and .bash_profile; works in bash and zsh.
# Read from the repo ($DOTFILES_DIR, default ~/.dotfiles), never copied to $HOME.
#
# The machine name is the first of:
#   1. $DOTFILES_MACHINE                one shell, or a test
#   2. ~/.config/dotfiles/machine       one word, written by setup.sh --machine NAME
#   3. machines/hosts                   "<hostname pattern> <name>" lines
#   4. default
# machines/default.sh is then sourced, followed by machines/<name>.sh. They set
#   DOTFILES_TAGS   what this machine opts in to (every tag is listed in
#                   machines/tags). A tag named after an opt-in profile loads
#                   that profile; other tags turn on parts of profiles, which
#                   test them with: if dotfiles_has consul; then ... fi
#   DOTFILES_SKIP   everyday profiles not loaded here, e.g. "vagrant"
#   DOTFILES_*      a few per-machine values, e.g. DOTFILES_AWS_PROFILE
#
#   dotfiles_machine     show the machine, where its name came from, skips and tags
#   dotfiles_profiles    print the profiles this shell loads, in order
#   dotfiles_has TAG     succeed when TAG is in DOTFILES_TAGS

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
DOTFILES_MACHINE_CONFIG="$HOME/.config/dotfiles/machine"

_dotfiles_resolve_machine() {
	local name="" from="" pat mname rest host="${HOST:-${HOSTNAME:-}}"
	# zsh treats a pattern held in a variable literally unless globsubst is on
	[ -n "${ZSH_VERSION:-}" ] && setopt local_options glob_subst
	if [ -n "${DOTFILES_MACHINE:-}" ]; then
		name=$DOTFILES_MACHINE from='$DOTFILES_MACHINE'
	elif [ -r "$DOTFILES_MACHINE_CONFIG" ]; then
		IFS= read -r name < "$DOTFILES_MACHINE_CONFIG" || true
		from=$DOTFILES_MACHINE_CONFIG
	fi
	if [ -z "$name" ] && [ -r "$DOTFILES_DIR/machines/hosts" ]; then
		while read -r pat mname rest || [ -n "${pat:-}" ]; do
			case "$pat" in ''|'#'*) continue ;; esac
			# shellcheck disable=SC2254 # $pat is a glob on purpose
			case "$host" in $pat) name=$mname from="machines/hosts ($pat)"; break ;; esac
		done < "$DOTFILES_DIR/machines/hosts"
	fi
	case "$name" in
		'') name=default from="no match" ;;
		*[!A-Za-z0-9_-]*)
			echo "⚠ dotfiles: ignoring machine name '$name' from $from (letters, digits, - and _ only); using default" >&2
			name=default from="invalid name" ;;
	esac
	if [ ! -r "$DOTFILES_DIR/machines/$name.sh" ]; then
		echo "⚠ dotfiles: no $DOTFILES_DIR/machines/$name.sh (from $from); using default" >&2
		name=default from="unknown machine"
	fi
	DOTFILES_MACHINE_NAME=$name
	DOTFILES_MACHINE_FROM=$from
}

dotfiles_has() {
	case " ${DOTFILES_TAGS:-} " in
		*" $1 "*) return 0 ;;
	esac
	return 1
}

# Profiles that load only on a machine with a tag of the same name.
# Agents and local models are opt-in too: a Mac gets only the ones it uses.
DOTFILES_OPTIN_PROFILES="bob instruqt openai atlasssian perl rust claude codex copilot gemini opencode grok ollama apple-fm"

# Every profile, in load order (language managers, cloud CLIs, then the rest).
# "zsh:" marks profiles bash does not load. Profiles that don't exist are left out.
dotfiles_profiles() {
	local entry name file
	for entry in brew zsh:python ruby go rust zsh:node zsh:perl aws azure gcloud \
		docker kubernetes vault terraform openai claude codex copilot gemini \
		opencode grok ollama apple-fm instruqt bob vscode \
		atlasssian hashicorp rancher vagrant github obsidian untl; do
		name=${entry#zsh:}
		if [ "$name" != "$entry" ] && [ -z "${ZSH_VERSION:-}" ]; then
			continue
		fi
		case " ${DOTFILES_SKIP:-} " in
			*" $name "*) continue ;;
		esac
		case " $DOTFILES_OPTIN_PROFILES " in
			*" $name "*) dotfiles_has "$name" || continue ;;
		esac
		file="$HOME/.${name}_profile"
		if [ -r "$file" ] && [ -f "$file" ]; then
			echo "$file"
		fi
	done
	return 0
}

# Obsidian vaults this Mac should have, one per line: "<kind> <name> <path>".
#   memory  the agent-memory vault (DOTFILES_OBSIDIAN_MEMORY), an Obsidian Sync vault
#   sync    other Obsidian Sync vaults
#   repo    vaults kept in git, cloned from GitHub (OWNER/REPO)
# Public ones come from the machine file (DOTFILES_OBSIDIAN_MEMORY,
# DOTFILES_OBSIDIAN_REPOS). Private ones are listed only on the Mac, in
# ~/.config/dotfiles/obsidian ("sync NAME" or "repo OWNER/REPO" lines), so
# their names never reach this public repo. Bad lines are reported on stderr.
DOTFILES_OBSIDIAN_DIR="$HOME/src/obsidian"
DOTFILES_OBSIDIAN_LOCAL="$HOME/.config/dotfiles/obsidian"
dotfiles_obsidian_vaults() {
	local kind name rest repo
	if [ -n "${DOTFILES_OBSIDIAN_MEMORY:-}" ]; then
		echo "memory $DOTFILES_OBSIDIAN_MEMORY $DOTFILES_OBSIDIAN_DIR/$DOTFILES_OBSIDIAN_MEMORY"
	fi
	{
		for repo in $(printf '%s' "${DOTFILES_OBSIDIAN_REPOS:-}"); do echo "repo $repo"; done
		[ -r "$DOTFILES_OBSIDIAN_LOCAL" ] && cat "$DOTFILES_OBSIDIAN_LOCAL"
	} | while read -r kind name rest || [ -n "${kind:-}" ]; do
		case "$kind" in ''|'#'*) continue ;; esac
		case "$kind:$name" in
			sync:*[!A-Za-z0-9._-]*|sync:|sync:.*) ;;
			sync:*) echo "sync $name $DOTFILES_OBSIDIAN_DIR/$name"; continue ;;
			repo:*/*/*|repo:*[!A-Za-z0-9._/-]*|repo:/*|repo:*/) ;;
			repo:*/*) echo "repo $name $HOME/src/github.com/$name"; continue ;;
		esac
		echo "⚠ dotfiles: ignoring Obsidian vault line: $kind $name" >&2
	done
	return 0
}

# Print tags in DOTFILES_TAGS that machines/tags doesn't list (typos).
dotfiles_unknown_tags() {
	local tag known="" line
	while read -r line _ || [ -n "${line:-}" ]; do
		case "$line" in ''|'#'*) continue ;; esac
		known="$known $line"
	done < "$DOTFILES_DIR/machines/tags"
	for tag in $(printf '%s' "${DOTFILES_TAGS:-}"); do
		case " $known " in *" $tag "*) ;; *) echo "$tag" ;; esac
	done
	return 0
}

dotfiles_machine() {
	local skip=${DOTFILES_SKIP:-} tags=${DOTFILES_TAGS:-}
	skip=${skip# } tags=${tags# }
	echo "machine:   $DOTFILES_MACHINE_NAME (from $DOTFILES_MACHINE_FROM)"
	echo "settings:  $DOTFILES_DIR/machines/$DOTFILES_MACHINE_NAME.sh"
	echo "skip:      ${skip:-none}"
	echo "tags:      ${tags:-none}"
	local unknown
	unknown="$(dotfiles_unknown_tags | tr '\n' ' ')"
	[ -z "$unknown" ] || echo "⚠ tags not in machines/tags: $unknown"
	if [ -e "$HOME/.config/dotfiles/machine.gitconfig" ]; then
		echo "gitconfig: $HOME/.config/dotfiles/machine.gitconfig"
	else
		echo "gitconfig: none"
	fi
	if [ "$DOTFILES_MACHINE_FROM" != "$DOTFILES_MACHINE_CONFIG" ] && [ "$DOTFILES_MACHINE_FROM" != '$DOTFILES_MACHINE' ]; then
		echo "ℹ name this machine: bash $DOTFILES_DIR/setup.sh --machine NAME"
	fi
}

DOTFILES_SKIP="" DOTFILES_TAGS=""
_dotfiles_resolve_machine
unset -f _dotfiles_resolve_machine
. "$DOTFILES_DIR/machines/default.sh"
if [ "$DOTFILES_MACHINE_NAME" != default ]; then
	. "$DOTFILES_DIR/machines/$DOTFILES_MACHINE_NAME.sh"
fi
