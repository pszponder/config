#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")

# Use the saved profile so routine sync does not switch or prune profiles.
# shellcheck source=profile.sh disable=SC1091
source "$scripts/profile.sh"
config=${XDG_CONFIG_HOME:-$HOME/.config}
if [[ ! -f $config/dotfiles/omarchy || $(resolve_profile "$config") != omarchy ]]; then
	printf 'The Omarchy profile must be saved and active. Run just dots omarchy bootstrap.\n' >&2
	exit 1
fi
bash "$scripts/../../setup.sh" dots --only dotfiles

# Earlier dotfiles created this entire set. Migrate only the full set of
# empty flags, once, so later user opt-outs survive future theme switches.
migrate_editor_toggles() {
	local THEME_STATE_PATH="$HOME/.local/state/theme"
	local dir="$HOME/.local/state/omarchy/toggles" flag
	local marker="$THEME_STATE_PATH/omarchy-editors-migrated"
	local flags=("$dir"/skip-{vscode,vscode-insiders,codium,cursor}-theme-changes)
	[[ ! -e $marker && -f $THEME_STATE_PATH/vscode-theme ]] || return 0
	mkdir -p "$THEME_STATE_PATH" || return 1
	for flag in "${flags[@]}"; do
		if [[ ! -f $flag || -s $flag || -L $flag ]]; then
			touch "$marker"
			return
		fi
	done
	mv -- "${flags[@]}" "$THEME_STATE_PATH/" && touch "$marker"
}

migrate_editor_toggles

bash "$scripts/omarchy-webapps.sh" sync

install -Dm644 -t "$HOME/.config/omarchy/icons/papercraft" \
	"$scripts/../dots/omarchy/icons/papercraft/"{gmail,google-drive,grok}.svg.tpl
omarchy-theme-set-icons
bash "$scripts/browser-policies.sh"
omarchy-theme-refresh

clock_format='ddd d MMM h:mm AP'
if [[ $(omarchy bar get omarchy.clock format) != "$clock_format" ]]; then
	omarchy bar set omarchy.clock format "$clock_format"
fi

world_clock_cities='[
	{"name":"Seattle","zone":"America/Los_Angeles"},
	{"name":"Denver","zone":"America/Denver"},
	{"name":"Chicago","zone":"America/Chicago"},
	{"name":"Toronto","zone":"America/Toronto"}
]'
current_cities=$(omarchy bar get omarchy.elsewhen cities)
updated_cities=$(jq -c --argjson added "$world_clock_cities" '
	($added + (. // [])) | reduce .[] as $city ([];
		if any(.[]; .name == $city.name) then . else . + [$city] end)
' <<<"${current_cities:-null}")
if [[ $updated_cities != "$(jq -c '. // []' <<<"${current_cities:-null}")" ]]; then
	omarchy bar set omarchy.elsewhen cities "$updated_cities" --json
fi

if [[ $(omarchy bar get omarchy.power showPercentage) != true ]]; then
	omarchy bar set omarchy.power showPercentage true --json
fi

omarchy bar put omarchy.active-window --after omarchy.workspaces
omarchy bar move omarchy.active-window --after omarchy.workspaces
omarchy bar put omarchy.media --section right --index 0
omarchy bar move omarchy.media --section right --index 0
omarchy bar put omarchy.dropbox --section right --index 1
omarchy bar move omarchy.dropbox --section right --index 1
omarchy bar put omarchy.tailscale --section right --index 2
omarchy bar move omarchy.tailscale --section right --index 2

dock_pins=(Gmail folio omarchy-browser omarchy-terminal com.microsoft.VSCode obsidian omawrite Discord)
if [[ $(omarchy dock pinned) != "$(printf '%s\n' "${dock_pins[@]}")" ]]; then
	omarchy dock pinned "${dock_pins[@]}"
fi

# Omarchy activates the newly installed theme, so install before setting Catppuccin.
if [[ ! -d "$HOME/.config/omarchy/themes/gruvbox-light-v2" ]]; then
	omarchy theme install https://github.com/bjarneo/omarchy-gruvbox-light-v2-theme.git
fi

current="$HOME/.local/state/omarchy/current"
wallpaper="$current/theme/backgrounds/1-totoro.webp"

if [[ $(omarchy theme current) != Catppuccin ]]; then
	OMARCHY_THEME_SKIP_BACKGROUND=1 omarchy theme set catppuccin
fi

if [[ $(omarchy hyprland corners) != rounded ]]; then
	omarchy hyprland corners rounded
fi

if [[ ! -f $wallpaper ]]; then
	printf 'Catppuccin wallpaper is missing: %s\n' "$wallpaper" >&2
	exit 1
fi
if [[ ! "$current/background" -ef $wallpaper ]]; then
	omarchy theme bg set "$wallpaper"
fi

font='CaskaydiaCove Nerd Font'
if ! omarchy font list | grep -Fx "$font" >/dev/null; then
	omarchy pkg add ttf-cascadia-code-nerd
fi
if [[ $(omarchy font current) != "$font" ]]; then
	omarchy font set "$font"
fi

omalt_tab_id='io.github.codesmith28.omalt-tab'
plugins=$(omarchy plugin list --json)
if ! jq -e --arg id "$omalt_tab_id" 'any(.[]; .id == $id and .enabled)' <<<"$plugins" >/dev/null; then
	if jq -e --arg id "$omalt_tab_id" 'any(.[]; .id == $id)' <<<"$plugins" >/dev/null; then
		omarchy plugin enable "$omalt_tab_id"
	else
		omarchy plugin add https://github.com/Codesmith28/omalt-tab.git --enable --yes
	fi
	hyprctl reload
fi

bash "$scripts/omarchy-bar-autohide.sh" --activate
