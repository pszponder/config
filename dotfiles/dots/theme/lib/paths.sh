# Shared locations for the theme helpers. Source after setting DOTFILES_THEME_PATH.
# shellcheck shell=bash disable=SC2034

# The current theme always lives under ~/.local/state/theme: app configs such as
# git/config and the Neovim plugin spec name this fixed path.
THEME_STATE_PATH="$HOME/.local/state/theme"
CURRENT_THEME_PATH="$THEME_STATE_PATH/current/theme"
CURRENT_THEME_NAME_PATH="$THEME_STATE_PATH/current/theme.name"
NEXT_THEME_PATH="$THEME_STATE_PATH/current/next-theme"
CURRENT_BACKGROUND_LINK="$THEME_STATE_PATH/current/background"
THEME_BACKGROUND_STATE_PATH="$THEME_STATE_PATH/theme-backgrounds"
THEME_SET_LOCK="$THEME_STATE_PATH/theme-set.lock"

# Themes, templates and hooks the user adds outside this checkout.
THEME_CONFIG_PATH="${XDG_CONFIG_HOME:-$HOME/.config}/theme"
USER_THEMES_PATH="$THEME_CONFIG_PATH/themes"
USER_TEMPLATES_PATH="$THEME_CONFIG_PATH/themed"
USER_BACKGROUNDS_PATH="$THEME_CONFIG_PATH/backgrounds"

# Themes and templates that ship with the dotfiles.
BUILTIN_THEMES_PATH="$DOTFILES_THEME_PATH/themes"
BUILTIN_TEMPLATES_PATH="$DOTFILES_THEME_PATH/themed"

# Omarchy's themes, where Omarchy is installed. They rank below the dotfiles'
# own, so `theme list` and `theme set` offer them and a dotfiles theme of the
# same name overlays Omarchy's files.
OMARCHY_THEMES_PATH="${OMARCHY_PATH:-/usr/share/omarchy}/themes"
OMARCHY_USER_THEMES_PATH="$HOME/.config/omarchy/themes"
THEME_SOURCE_PATHS=("$OMARCHY_THEMES_PATH" "$OMARCHY_USER_THEMES_PATH" "$BUILTIN_THEMES_PATH" "$USER_THEMES_PATH")

# These paired themes use the native desktop palette on Omarchy when available.
uses_omarchy_palette() {
	case "$1" in
	gruvbox | gruvbox-light | tokyo-night | tokyo-day) ;;
	*) return 1 ;;
	esac
	[[ -n ${DOTFILES_THEME_FROM_OMARCHY:-} ]] || command -v omarchy-theme-set >/dev/null || return 1
	[[ -d $OMARCHY_THEMES_PATH/$1 || -d $OMARCHY_USER_THEMES_PATH/$1 ]]
}

# Print the folders that hold a theme, lowest priority first.
theme_folders() {
	local root
	for root in "${THEME_SOURCE_PATHS[@]}"; do
		if [[ -d $root/$1 ]]; then
			printf '%s\n' "$root/$1"
		fi
	done
}

# Turn the name theme-list shows (Catppuccin Latte) into its folder name
# (catppuccin-latte), unless a folder has exactly the given name.
theme_folder_name() {
	local name=$1
	if [[ -z $(theme_folders "$name") ]]; then
		name=$(tr '[:upper:]' '[:lower:]' <<<"$name" | tr ' ' '-')
		# Resolve previous bundled names while honoring a separately installed theme.
		case "$name" in
		gruvbox-v2 | gruvbox-light-v2)
			[[ -n $(theme_folders "$name") ]] || name=${name%-v2}
			;;
		esac
	fi
	printf '%s' "$name"
}

# Print the file a staged background was copied from. current/theme is
# replaced on every switch, so a desktop that keeps the wallpaper's path needs
# the source. A symlinked source is never followed; without a match the staged
# path is printed.
# Usage: background_source <staged-file> <theme-folder-name>
background_source() {
	local staged=$1 theme=$2 name dir
	local -a folders=()
	name=${staged##*/}
	if [[ -n $theme && $staged == "$CURRENT_THEME_PATH/backgrounds/"* ]]; then
		# The last folder's copy is the one that was staged.
		mapfile -t folders < <(theme_folders "$theme" | tac)
		for dir in "${folders[@]}"; do
			if [[ -f $dir/backgrounds/$name && ! -L $dir/backgrounds/$name ]] &&
				cmp -s "$dir/backgrounds/$name" "$staged"; then
				printf '%s' "$dir/backgrounds/$name"
				return
			fi
		done
	fi
	printf '%s' "$staged"
}

# Helpers call each other by name.
case ":$PATH:" in
*":$DOTFILES_THEME_PATH/bin:"*) ;;
*) PATH="$DOTFILES_THEME_PATH/bin:$PATH" ;;
esac
export DOTFILES_THEME_PATH PATH
