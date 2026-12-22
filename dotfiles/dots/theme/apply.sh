#!/usr/bin/env bash
# Install generated colors without replacing unrelated user settings.
set -euo pipefail
target=$1
mode=$2
kind=$3
desktop=$4
opencode_theme=${5:-system}
config=${XDG_CONFIG_HOME:-$HOME/.config}
active=$config/theme/current
bat_dir=${BAT_CONFIG_DIR:-$config/bat}
codex_dir=${CODEX_HOME:-$HOME/.codex}
flavour=$(<"$active/flavour")
source_dir=$(dirname "$(realpath "$0")")/..
warn() { echo "theme: $*" >&2; }

# Preserve permissions, ignore symlinks into checkouts and avoid no-op writes.
edit() {
	local file=$1 expression=$2
	[[ -f $file ]] || return 0
	if [[ -L $file && ! $file -ef $source_dir/bat/config ]]; then
		warn "skipping linked $file"
		return
	fi
	if sed -E "$expression" "$file" | cmp -s - "$file"; then return 0; fi
	sed -E -i "$expression" "$file"
}

publish() {
	local input=$1 file=$2 tmp
	if [[ -L $file ]]; then
		warn "skipping linked $file"
		return 0
	fi
	if cmp -s "$input" "$file"; then return 0; fi
	mkdir -p "${file%/*}"
	tmp=$(mktemp "$file.XXXXXXXX")
	cat "$input" >"$tmp"
	mv -fT "$tmp" "$file"
}

apply_cli() {
	local bat="Catppuccin ${flavour^}" codex="catppuccin-$flavour"
	local atuin="catppuccin-$flavour-teal" btop="catppuccin_$flavour.theme" tool
	if [[ $kind == custom ]]; then
		bat=dotfiles-$target
		codex=$bat
		if [[ -r $active/syntax-theme ]]; then bat=$(<"$active/syntax-theme"); fi
		atuin=dotfiles
		btop=dotfiles.theme
		if [[ -f $codex_dir/config.toml ]]; then
			publish "$active/syntax.tmTheme" "$codex_dir/themes/$codex.tmTheme"
		fi
		if [[ -f $bat_dir/config && $bat == dotfiles-* ]]; then
			publish "$active/syntax.tmTheme" "$bat_dir/themes/$bat.tmTheme"
			if tool=$(command -v bat || command -v batcat); then
				if [[ ! -f $bat_dir/themes/$bat.tmTheme || $bat_dir/themes/$bat.tmTheme -nt ${XDG_CACHE_HOME:-$HOME/.cache}/bat/themes.bin ]] ||
					! "$tool" --list-themes | grep -Fx "$bat" >/dev/null; then
					"$tool" cache --build >/dev/null
				fi
			fi
		fi
		if [[ -f $config/atuin/config.toml ]]; then publish "$active/atuin.toml" "$config/atuin/themes/dotfiles.toml"; fi
		if [[ -f $config/btop/btop.conf && ! -e $config/dotfiles/omarchy ]]; then publish "$active/btop.theme" "$config/btop/themes/dotfiles.theme"; fi
	fi
	edit "$bat_dir/config" "s/^--theme=\"(Catppuccin (Mocha|Latte)|gruvbox-(dark|light)|dotfiles-[a-z0-9_-]+)\"$/--theme=\"$bat\"/"
	edit "$config/atuin/config.toml" "s/^name = \"(catppuccin-(mocha|latte)-teal|dotfiles)\"$/name = \"$atuin\"/"
	if [[ -f $codex_dir/config.toml ]]; then
		local before
		before=$(sed -n '/^\[tui\]$/,/^\[/{ /^theme = /p; }' "$codex_dir/config.toml")
		edit "$codex_dir/config.toml" "/^\\[tui\\]$/,/^\\[/s/^theme = \"(catppuccin-(mocha|latte)|dotfiles-[a-z0-9_-]+)\"$/theme = \"$codex\"/"
		if [[ $before != "theme = \"$codex\"" ]]; then
			if grep -Fxq "theme = \"$codex\"" "$codex_dir/config.toml"; then
				warn "Running Codex CLI sessions: choose $codex in /theme for syntax colors, or resume in a fresh process."
			else
				warn "Codex CLI has an unmanaged theme setting. Use /theme to select $codex."
			fi
		fi
	fi
	if [[ ! -e $config/dotfiles/omarchy ]]; then
		edit "$config/btop/btop.conf" "s/^color_theme = \"(catppuccin_(mocha|latte)|dotfiles)\\.theme\"$/color_theme = \"$btop\"/"
	fi
}

apply_vscode() {
	local file=$config/Code/User/settings.json base="${mode^} Modern" tmp mapping extension name native=no installed
	[[ -f $file && ! -L $file ]] || return 0
	# VS Code uses JSONC. Keep comments, key ordering and other preferences.
	mapping=$source_dir/../themes/$target/vscode.json
	if [[ ! -f $mapping ]]; then
		mapping=${XDG_STATE_HOME:-$HOME/.local/state}/theme/imports/$target/vscode.json
	fi
	if [[ $kind == builtin ]]; then
		mapping=$source_dir/../themes/catppuccin-$flavour/vscode.json
		base="Catppuccin ${flavour^}"
	fi
	if [[ -f $mapping ]] && command -v jq >/dev/null && command -v code >/dev/null &&
		name=$(jq -er '.name | strings | select(test("^[a-zA-Z0-9 _().+-]+$"))' "$mapping") &&
		extension=$(jq -er '.extension | strings | select(test("^[a-zA-Z0-9_-]+[.][a-zA-Z0-9_-]+$"))' "$mapping"); then
		installed=$(code --list-extensions 2>/dev/null) || installed=
		if grep -Fxiq "$extension" <<<"$installed" || timeout 90 code --install-extension "$extension" >/dev/null 2>&1; then
			base=$name
			native=yes
		else
			warn "could not install $extension for VS Code"
		fi
	fi
	tmp=$(mktemp "$file.XXXXXXXX")
	if grep -q 'BEGIN dotfiles palette' "$file" && ! grep -q 'END dotfiles palette' "$file"; then
		rm -f "$tmp"
		warn "incomplete VS Code palette block"
		return
	fi
	sed '/^ *\/\/ BEGIN dotfiles palette$/,/^ *\/\/ END dotfiles palette$/d' "$file" >"$tmp"
	if ! grep -Eq '"workbench.colorTheme"[[:space:]]*:' "$tmp"; then
		sed -i '0,/^[[:space:]]*{/s//&\n  "workbench.colorTheme": "",/' "$tmp"
	fi
	sed -E -i "s/(\"workbench.colorTheme\": *)\"[^\"]*\"/\\1\"$base\"/;s/(\"workbench.iconTheme\": *)\"catppuccin-(mocha|latte)\"/\\1\"catppuccin-$flavour\"/" "$tmp"
	if [[ $kind == custom && $native == no ]]; then
		if grep -Eq '"(workbench.colorCustomizations|editor.tokenColorCustomizations)"' "$tmp"; then
			warn "preserving existing VS Code color overrides"
		else
			sed -i "/\"workbench.colorTheme\"/r $active/vscode.jsonc" "$tmp"
		fi
	fi
	chmod --reference="$file" "$tmp"
	if cmp -s "$file" "$tmp"; then rm "$tmp"; else mv -fT "$tmp" "$file"; fi
}

obsidian_live() {
	local id=$1 enabled dark result expected actual
	local -a cli=(timeout 5 obsidian "vault=$id")
	enabled=$("${cli[@]}" snippets:enabled) || return 1
	if ! grep -Fxq dotfiles-palette <<<"$enabled"; then
		result=$("${cli[@]}" snippet:enable name=dotfiles-palette) || return 1
		[[ $result == *"Enabled: dotfiles-palette"* ]] || return 1
	fi
	# Inspect the loaded mode before toggling. A stale appearance.json is
	# insufficient when the running vault owns its preferences.
	dark=$("${cli[@]}" eval 'code=document.body.classList.contains("theme-dark")') || return 1
	case "$dark:$mode" in
	"=> true:light" | "=> false:dark") "${cli[@]}" command id=theme:toggle-light-dark >/dev/null || return 1 ;;
	"=> true:dark" | "=> false:light") ;;
	*) return 1 ;;
	esac
	# Obsidian normally watches snippet changes. Verify the CSS actually
	# reached the window before reporting success after an atomic rename.
	expected=$(jq -r '.bg' "$active/palette.json") || return 1
	actual=$("${cli[@]}" eval 'code=getComputedStyle(document.body).getPropertyValue("--background-primary").trim()') || return 1
	if [[ $actual != "=> $expected" ]]; then
		"${cli[@]}" snippet:disable name=dotfiles-palette >/dev/null || return 1
		"${cli[@]}" snippet:enable name=dotfiles-palette >/dev/null || return 1
		actual=$("${cli[@]}" eval 'code=getComputedStyle(document.body).getPropertyValue("--background-primary").trim()') || return 1
		[[ $actual == "=> $expected" ]] || return 1
	fi
}

apply_obsidian() {
	local registry=$config/obsidian/obsidian.json vault file tmp id
	[[ -f $registry ]] || return 0
	command -v jq >/dev/null || {
		warn 'jq needed for Obsidian'
		return
	}
	while IFS= read -r -d '' id && IFS= read -r -d '' vault; do
		file=$vault/.obsidian/appearance.json
		[[ -d $vault/.obsidian && ! -L $file ]] || continue
		publish "$active/obsidian.css" "$vault/.obsidian/snippets/dotfiles-palette.css"
		if [[ -S $config/obsidian/SingletonSocket || -L $config/obsidian/SingletonLock ]]; then
			if jq -e '.cli == true' "$registry" >/dev/null && command -v obsidian >/dev/null; then
				obsidian_live "$id" || warn "Obsidian did not confirm live sync. Check Appearance → CSS snippets → dotfiles-palette."
			else
				warn "Obsidian is running. Enable dotfiles-palette under Appearance → CSS snippets and enable the CLI for automatic mode changes."
			fi
			continue
		fi
		tmp=$(mktemp "$file.XXXXXXXX")
		if jq --arg theme "$([[ $mode == dark ]] && echo obsidian || echo moonstone)" '
			.theme = $theme | .enabledCssSnippets = ((.enabledCssSnippets // []) |
			if index("dotfiles-palette") then . else . + ["dotfiles-palette"] end)
		' < <(if [[ -f $file ]]; then cat "$file"; else echo '{}'; fi) >"$tmp" && [[ -s $tmp ]]; then
			publish "$tmp" "$file"
		else
			warn "could not update $file"
		fi
		rm -f "$tmp"
	done < <(jq -j '.vaults | to_entries[] | select(.value.open == true) | .key, "\u0000", .value.path, "\u0000"' "$registry")
}

apply_firefox() {
	local profile chrome sheet native=no
	# Stop writing static overrides before Firefox first starts with the
	# new policy. extensions.json only reflects the previous session then.
	if [[ -f $config/noctalia/config.toml ]] &&
		grep -Eq '^enable_community_templates = true' "$config/noctalia/config.toml" &&
		grep -Eq '^community_ids = .*"pywalfox"' "$config/noctalia/config.toml"; then
		native=yes
	fi
	for profile in "$config"/mozilla/firefox/* "$HOME"/.mozilla/firefox/*; do
		[[ -f $profile/prefs.js ]] || continue
		chrome=$profile/chrome
		sheet=$chrome/userChrome.css
		if [[ -L $sheet || (-e $sheet && ! -f $sheet) ]]; then continue; fi
		# A static !important override would mask a running theme extension.
		# Leave the import intact, but make our own stylesheet inert.
		if [[ $native == yes ]] || { [[ -f $profile/extensions.json ]] && command -v jq >/dev/null &&
			jq -e 'any(.addons[]?; .id == "pywalfox@frewacom.org" and .active)' "$profile/extensions.json" >/dev/null; }; then
			if [[ -f $chrome/dotfiles-palette.css ]]; then
				publish /dev/null "$chrome/dotfiles-palette.css"
			fi
			continue
		fi
		if ! cmp -s "$active/firefox.css" "$chrome/dotfiles-palette.css"; then
			warn "Firefox needs a restart to reload its toolbar stylesheet. Live sync requires Pywalfox."
		fi
		publish "$active/firefox.css" "$chrome/dotfiles-palette.css"
		if [[ ! -s $sheet ]]; then
			echo '@import url("dotfiles-palette.css");' >"$sheet"
		elif ! grep -q 'dotfiles-palette.css' "$sheet"; then
			warn "existing $sheet preserved. Import dotfiles-palette.css manually."
		fi
	done
}

apply_opencode() {
	local file=$config/opencode/cli.json selected_mode=$mode tmp
	[[ -f $file && ! -L $file ]] && command -v jq >/dev/null || return 0
	if [[ $opencode_theme == system ]]; then selected_mode=system; fi
	tmp=$(mktemp "$file.XXXXXXXX")
	if jq --arg name "$opencode_theme" --arg mode "$selected_mode" '
		.theme = (((.theme // {}) | if type == "object" then . else {} end) + {$name, $mode})
	' "$file" >"$tmp"; then
		if ! cmp -s "$file" "$tmp"; then
			chmod --reference="$file" "$tmp"
			mv -fT "$tmp" "$file"
		fi
	else
		warn "could not update the OpenCode theme in $file"
	fi
	rm -f "$tmp"
}

apply_cli
apply_opencode
if [[ $desktop == yes ]]; then
	edit "$config/ghostty/config.ghostty" 's|^theme = light:Catppuccin Latte,dark:Catppuccin Mocha$|config-file = ?../theme/current/ghostty.conf|'
	apply_vscode
	apply_obsidian
	apply_firefox
fi
