#!/usr/bin/env bash
# Exercise the theme command in a temporary home.
# Recording stand-ins replace pkill, bat, editors and gsettings, so no running
# app is signalled and no host setting changes.
set -Eeuo pipefail

current=.local/state/theme/current

# Apply both bundled themes and check what each app reads.
test_bundled() {
	local dir=$HOME/$current/theme
	grep -qx 'Catppuccin Latte' <<<"$(theme list)"
	theme set catppuccin
	[[ $(theme current) == Catppuccin && $(theme color mode) == dark ]]
	if grep -rlI '{{' "$dir"; then exit 1; fi
	# A file the theme ships wins over the template of the same name.
	cmp "$dir/btop.theme" dots/theme/themes/catppuccin/btop.theme
	grep -q 'aether' dots/theme/themed/neovim.lua.tpl
	grep -q 'catppuccin-mocha' "$dir/neovim.lua"
	grep -qx $'\tdark = true' "$dir/delta.gitconfig"
	# 35% red over the Mocha base, as catppuccin/delta computes it.
	grep -q 'minus-emph-style = bold syntax "#694459"' "$dir/delta.gitconfig"
	[[ $(readlink "$HOME/.config/btop/themes/dotfiles.theme") == "$dir/btop.theme" ]]
	[[ $(readlink "$HOME/.config/atuin/themes/dotfiles.toml") == "$dir/atuin.toml" ]]
	[[ $(readlink "$HOME/.config/bat/themes/dotfiles.tmTheme") == "$dir/bat.tmTheme" ]]
	grep -qx 'bat <cache> <--build>' "$LOG"
	grep -qx 'pkill <-SIGUSR2> <-x> <btop>' "$LOG"
	grep -Fxq 'pkill <-SIGUSR2> <--require-handler> <-x> <ghostty|\.ghostty-wrappe>' "$LOG"
	# Agents without a config directory are left alone.
	[[ ! -e $HOME/.claude && ! -e $HOME/.pi ]]

	theme toggle
	[[ $(theme current --folder) == catppuccin-latte && $(theme color mode) == light ]]
	grep -qx $'\tlight = true' "$dir/delta.gitconfig"
	grep -q 'catppuccin-latte' "$dir/neovim.lua"
	theme toggle
	[[ $(theme current --folder) == catppuccin ]]
	[[ ! -e $HOME/$current/next-theme && ! -e $dir.old ]]
}

# A theme with only a palette gets every file from the templates.
test_palette_only() {
	local dir=$HOME/$current/theme
	mkdir -p "$HOME/.config/theme/themes/plain"
	cat >"$HOME/.config/theme/themes/plain/colors.toml" <<'EOF'
accent = "#7aa2f7"
background = "#1a1b26"
foreground = "#c0caf5"
red = "#f7768e"
green = "#9ece6a"
yellow = "#e0af68"
blue = "#7aa2f7"
magenta = "#bb9af7"
cyan = "#7dcfff"
EOF
	theme set Plain
	[[ $(theme color mode) == dark ]]
	if grep -rlI '{{' "$dir"; then exit 1; fi
	grep -q 'theme\[main_bg\]="#1a1b26"' "$dir/btop.theme"
	grep -q '"omacom/aether.nvim"' "$dir/neovim.lua"
	grep -q '<string>#1a1b26</string>' "$dir/bat.tmTheme"
	grep -q 'bg:#1a1b26' "$dir/fzf.opts"
	[[ $(theme dir plain) == "$HOME/.config/theme/themes/plain" ]]
}

# A theme cloned from a repo cannot ship code or follow links out of its folder.
test_installed_theme() {
	local dir=$HOME/$current/theme theme=$HOME/.config/theme/themes/stranger
	mkdir -p "$theme/.git" "$theme/backgrounds"
	cp dots/theme/themes/catppuccin/colors.toml "$theme/"
	echo 'os.execute("touch pwned")' >"$theme/neovim.lua"
	echo 'command = touch pwned' >"$theme/ghostty.conf"
	echo '{"name": "x", "extension": "evil.extension"}' >"$theme/vscode.json"
	echo 'theme[main_bg]="#123456"' >"$theme/btop.theme"
	ln -s /etc/hostname "$theme/backgrounds/leak.png"
	theme set stranger 2>"$tmp/stderr"
	grep -q 'Ignored in .*: ghostty.conf neovim.lua vscode.json' "$tmp/stderr"
	if grep -q pwned "$dir/neovim.lua" "$dir/ghostty.conf"; then exit 1; fi
	grep -q 'aether' "$dir/neovim.lua"
	[[ ! -e $dir/vscode.json && ! -e $dir/backgrounds/leak.png ]]
	grep -qx 'theme\[main_bg\]="#123456"' "$dir/btop.theme"
}

# Themes older than colors.toml still get a palette, from their Alacritty colours.
test_legacy_theme() {
	local theme=$HOME/.config/theme/themes/legacy
	mkdir -p "$theme/.git"
	cat >"$theme/alacritty.toml" <<'EOF'
[colors.primary]
background = "#eff1f5"
foreground = "#4c4f69"
[colors.normal]
black = "#5c5f77"
red = "#d20f39"
green = "#40a02b"
yellow = "#df8e1d"
blue = "#1e66f5"
magenta = "#ea76cb"
cyan = "#179299"
white = "#acb0be"
EOF
	theme set legacy 2>/dev/null
	[[ $(theme color background) == "#eff1f5" && $(theme color mode) == light ]]
	[[ ! -e $HOME/$current/theme/alacritty.toml ]]
}

# Reselecting a theme moves to its next background; refresh keeps the current one.
test_backgrounds() {
	local backgrounds=$HOME/.config/theme/backgrounds/catppuccin
	local shipped=$HOME/$current/theme/backgrounds
	mkdir -p "$backgrounds"
	: >"$backgrounds/a.png"
	: >"$backgrounds/b.png"
	# Returning to a theme brings back the background it had, here the shipped one.
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$shipped/catppuccin-mocha.png" ]]
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/a.png" ]]
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/b.png" ]]
	theme refresh
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/b.png" ]]
	theme set catppuccin-latte
	[[ $(readlink "$HOME/$current/background") == "$shipped/catppuccin-latte.png" ]]
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/b.png" ]]
}

# Agents get the generated theme once their config exists, and select it on request.
test_agents_and_hooks() {
	mkdir -p "$HOME/.claude" "$HOME/.pi/agent" "$HOME/.config/theme/hooks/theme-set.d"
	# shellcheck disable=SC2016
	echo 'echo "$1" >"$HOME/hook-ran"' >"$HOME/.config/theme/hooks/theme-set.d/10-record"
	theme set catppuccin-latte
	[[ $(<"$HOME/hook-ran") == catppuccin-latte ]]
	grep -q '"name": "Dotfiles"' "$HOME/.claude/themes/dotfiles.json"
	grep -q '"name": "dotfiles"' "$HOME/.pi/agent/themes/dotfiles.json"
	[[ ! -e $HOME/.claude/settings.json ]]
	theme activate claude
	theme activate pi
	[[ $(jq -r .theme "$HOME/.claude/settings.json") == custom:dotfiles ]]
	[[ $(jq -r .theme "$HOME/.pi/agent/settings.json") == dotfiles ]]
}

# Configured editors get the theme's marketplace theme or the generated one.
# GNOME follows the mode only inside a desktop session.
test_editors_and_gnome() {
	local settings=$HOME/.config/Code/User/settings.json ext=$HOME/.vscode/extensions
	mkdir -p "$HOME/.config/Code"
	theme set catppuccin
	[[ $(<"$HOME/.local/state/theme/vscode-theme") == "Catppuccin Mocha" ]]
	grep -q '"workbench.colorTheme": "Catppuccin Mocha"' "$settings"
	grep -qx 'code <--install-extension> <catppuccin.catppuccin-vsc>' "$LOG"
	# Unconfigured editors and a session without D-Bus are left alone.
	[[ ! -e $HOME/.config/VSCodium && ! -e $HOME/.cursor ]]
	if grep -q '^gsettings' "$LOG"; then exit 1; fi

	theme set plain
	grep -q '"workbench.colorTheme": "Dotfiles"' "$settings"
	jq -e '.contributes.themes[0].uiTheme == "vs-dark"' "$ext/dotfiles-theme/package.json" >/dev/null
	jq -e 'any(.identifier.id == "local.dotfiles-theme")' "$ext/extensions.json" >/dev/null
	grep -q '"editor.background": "#1a1b26"' "$ext/dotfiles-theme/themes/dotfiles-color-theme.json"

	DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent theme set catppuccin-latte
	grep -qx 'gsettings <set> <org.gnome.desktop.interface> <color-scheme> <prefer-light>' "$LOG"
	grep -qx 'gsettings <set> <org.gnome.desktop.interface> <gtk-theme> <Adwaita>' "$LOG"
	# GNOME gets the background's source file for both modes.
	local uri=file://$PWD/dots/theme/themes/catppuccin-latte/backgrounds/catppuccin-latte.png
	grep -qx "gsettings <set> <org.gnome.desktop.background> <picture-uri> <$uri>" "$LOG"
	grep -qx "gsettings <set> <org.gnome.desktop.background> <picture-uri-dark> <$uri>" "$LOG"
	# A path with spaces and symbols is percent-encoded.
	mkdir -p "$HOME/.config/theme/backgrounds/plain"
	cp dots/theme/themes/catppuccin/backgrounds/catppuccin-mocha.png "$HOME/.config/theme/backgrounds/plain/my wall #1.png"
	DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent theme set plain
	grep -qx "gsettings <set> <org.gnome.desktop.background> <picture-uri> <file://$HOME/.config/theme/backgrounds/plain/my%20wall%20%231.png>" "$LOG"
	rm -r "$HOME/.config/theme/backgrounds/plain"
}

# Noctalia gets the palette, mode and source background, and only on a change.
# Its mode switch drives the theme through `theme mode`.
test_noctalia() {
	local state=$tmp/noctalia palettes=$HOME/.config/noctalia/palettes sets
	rm -rf "$HOME/.config/theme/backgrounds"
	mkdir -p "$state"
	printf 'dark' >"$state/theme-mode"
	printf 'builtin Noctalia' >"$state/color-scheme"
	: >"$state/wallpaper"
	cat >"$tmp/bin/noctalia" <<'STUB'
#!/usr/bin/env bash
# Answer like a running Noctalia, keeping its settings in files.
[[ ! -e $NOCTALIA_STUB/down && $1 == msg ]] || exit 1
cmd=$2
shift 2
case $cmd in
*-get) cat "$NOCTALIA_STUB/${cmd%-get}" ;;
*-set)
	echo "noctalia $cmd $*" >>"$LOG"
	printf '%s' "$*" >"$NOCTALIA_STUB/${cmd%-set}"
	echo ok
	;;
*) exit 1 ;;
esac
STUB
	chmod +x "$tmp/bin/noctalia"
	export NOCTALIA_STUB=$state

	theme set catppuccin
	[[ $(<"$state/color-scheme") == "builtin Catppuccin" && $(<"$state/theme-mode") == dark ]]
	[[ $(<"$state/wallpaper") == "$PWD/dots/theme/themes/catppuccin/backgrounds/catppuccin-mocha.png" ]]
	[[ ! -e $palettes ]]
	sets=$(grep -c '^noctalia' "$LOG")
	theme refresh
	theme sync
	[[ $(grep -c '^noctalia' "$LOG") == "$sets" ]]

	# Noctalia's own toggle reports light; the default light theme follows once.
	theme mode light
	[[ $(theme current --folder) == catppuccin-latte && $(<"$state/theme-mode") == light ]]
	[[ $(<"$state/wallpaper") == */catppuccin-latte/backgrounds/catppuccin-latte.png ]]
	sets=$(grep -c '^noctalia' "$LOG")
	theme mode light
	[[ $(grep -c '^noctalia' "$LOG") == "$sets" ]]

	# Other themes get a generated palette, which is set again after it changes.
	theme set plain
	[[ $(<"$state/color-scheme") == "custom Dotfiles" && $(<"$state/theme-mode") == dark ]]
	jq -e '.version == 2 and .dark.primary == "#7aa2f7" and .light.surface == "#1a1b26"' "$palettes/Dotfiles.json" >/dev/null
	sets=$(grep -c '^noctalia color-scheme-set' "$LOG")
	sed -i 's/^accent = .*/accent = "#ff9e64"/' "$HOME/.config/theme/themes/plain/colors.toml"
	theme refresh
	[[ $(grep -c '^noctalia color-scheme-set' "$LOG") == $((sets + 1)) ]]
	jq -e '.dark.primary == "#ff9e64"' "$palettes/Dotfiles.json" >/dev/null

	# An installed theme may only name a builtin or community palette.
	echo 'custom ../../escape' >"$HOME/.config/theme/themes/stranger/noctalia-palette"
	theme set stranger 2>/dev/null
	[[ $(<"$state/color-scheme") == "custom Dotfiles" ]]

	# Without a running Noctalia the switch still succeeds.
	touch "$state/down"
	sets=$(grep -c '^noctalia' "$LOG")
	theme set catppuccin
	[[ $(grep -c '^noctalia' "$LOG") == "$sets" ]]
}

# Omarchy's themes are offered too, and each side's switch reaches the other once.
test_omarchy() {
	local share=$OMARCHY_PATH omarchy_themes=$HOME/.config/omarchy/themes
	local omarchy_state=$HOME/.local/state/omarchy
	mkdir -p "$share/themes/tokyo-night" "$share/themes/rose-pine" "$share/themes/handheld" \
		"$HOME/.config/omarchy/hooks/theme-set.d" "$omarchy_themes/cloned/.git"
	sed 's/^background = .*/background = "#1a1b26"/' dots/theme/themes/catppuccin/colors.toml >"$share/themes/tokyo-night/colors.toml"
	cp dots/theme/themes/catppuccin-latte/colors.toml "$share/themes/rose-pine/"
	cp dots/theme/themes/catppuccin/colors.toml "$share/themes/handheld/"
	echo 'some-board' >"$share/themes/handheld/hardware"
	cp dots/theme/themes/catppuccin/colors.toml "$omarchy_themes/cloned/"
	echo 'os.execute("touch pwned")' >"$omarchy_themes/cloned/neovim.lua"
	cp dots/omarchy/hooks/theme-set.d/50-dotfiles "$HOME/.config/omarchy/hooks/theme-set.d/"
	mkdir -p "$HOME/.local/bin"
	ln -sf "$PWD/dots/bin/theme" "$HOME/.local/bin/theme"
	# Like Omarchy: record the theme, then run the theme-set hooks.
	cat >"$tmp/bin/omarchy-theme-set" <<'STUB'
#!/usr/bin/env bash
echo "omarchy-theme-set <$1> to=${DOTFILES_THEME_TO_OMARCHY:-}" >>"$LOG"
mkdir -p "$HOME/.local/state/omarchy/current"
echo "$1" >"$HOME/.local/state/omarchy/current/theme.name"
for hook in "$HOME"/.config/omarchy/hooks/theme-set.d/*; do
	bash "$hook" "$1"
done
STUB
	printf '%s\n' '#!/bin/sh' 'exit 1' >"$tmp/bin/omarchy-theme-available"
	chmod +x "$tmp/bin/omarchy-theme-set" "$tmp/bin/omarchy-theme-available"

	# Count the dotfiles' switches through their own theme-set hook.
	# shellcheck disable=SC2016
	echo 'echo "$1" >>"$HOME/dotfiles-switches"' >"$HOME/.config/theme/hooks/theme-set.d/20-count"
	grep -qx 'Tokyo Night' <<<"$(theme list)"
	grep -qx 'Cloned' <<<"$(theme list)"
	if grep -qx 'Handheld' <<<"$(theme list)"; then exit 1; fi

	# The theme command hands the desktop to Omarchy, whose hook does nothing.
	theme set "Tokyo Night"
	[[ $(theme current --folder) == tokyo-night && $(theme color background) == "#1a1b26" ]]
	[[ $(<"$omarchy_state/current/theme.name") == tokyo-night ]]
	[[ $(grep -c '^omarchy-theme-set' "$LOG") == 1 && $(<"$HOME/dotfiles-switches") == tokyo-night ]]
	grep -qx 'omarchy-theme-set <tokyo-night> to=1' "$LOG"
	[[ -e $omarchy_state/toggles/skip-vscode-theme-changes ]]
	# Omarchy already shows it, so a refresh leaves Omarchy's background alone.
	theme refresh
	[[ $(grep -c '^omarchy-theme-set' "$LOG") == 1 ]]

	# A switch in Omarchy's menu runs the hook, which applies the dotfiles' apps.
	omarchy-theme-set rose-pine
	[[ $(theme current --folder) == rose-pine && $(theme color mode) == light ]]
	[[ $(grep -c '^omarchy-theme-set' "$LOG") == 2 ]]
	[[ $(tail -n 1 "$HOME/dotfiles-switches") == rose-pine && $(wc -l <"$HOME/dotfiles-switches") == 3 ]]

	# A theme Omarchy lacks is linked for it, unless it came from a repository.
	theme set plain
	[[ $(readlink "$omarchy_themes/plain") == "$HOME/.config/theme/themes/plain" ]]
	[[ $(<"$omarchy_state/current/theme.name") == plain ]]
	theme set stranger 2>"$tmp/stderr"
	grep -q 'install stranger with omarchy-theme-install' "$tmp/stderr"
	[[ ! -e $omarchy_themes/stranger && $(<"$omarchy_state/current/theme.name") == plain ]]

	# An Omarchy theme cloned from a repository is held to the same rules.
	omarchy-theme-set cloned 2>"$tmp/stderr"
	[[ $(theme current --folder) == cloned ]]
	grep -q "Ignored in $omarchy_themes/cloned: neovim.lua" "$tmp/stderr"
	if grep -q pwned "$HOME/$current/theme/neovim.lua"; then exit 1; fi

	theme remove tokyo-night 2>"$tmp/stderr" && exit 1
	grep -q 'belongs to Omarchy' "$tmp/stderr"
	rm "$tmp/bin/omarchy-theme-set"
}

# Desktop apps get the theme once they have a config directory, and select it on request.
test_desktop_apps() {
	local zed=$HOME/.config/zed vault=$HOME/notes herdr=$HOME/.config/herdr-app
	theme set catppuccin
	[[ ! -e $zed && ! -e $herdr && ! -e $HOME/.config/obsidian && ! -e $HOME/.codex ]]
	grep -qx 'pkill <-SIGUSR2> <-x> <opencode>' "$LOG"

	mkdir -p "$zed" "$vault/.obsidian" "$HOME/elsewhere" "$herdr" "$HOME/.codex" "$HOME/.config/obsidian"
	jq -n --arg a "$vault" --arg b "$HOME/elsewhere" '{vaults: {a: {path: $a}, b: {path: $b}}}' >"$HOME/.config/obsidian/obsidian.json"
	# shellcheck disable=SC2016
	printf '%s\n' '#!/usr/bin/env bash' '[[ $1 == --version ]] && echo "herdr-app 0.1.12" && exit' 'echo "herdr-app $*" >>"$LOG"' >"$tmp/bin/herdr-app"
	chmod +x "$tmp/bin/herdr-app"
	theme set plain
	jq -e '.themes[0].appearance == "dark" and .themes[0].style["editor.background"] == "#1a1b26"' "$zed/themes/dotfiles.json" >/dev/null
	grep -q -- '--background-primary: #1a1b26' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--bold-color: #7aa2f7;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--list-marker-color: #7aa2f7;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	jq -e '.name == "Dotfiles"' "$vault/.obsidian/themes/Dotfiles/manifest.json" >/dev/null
	[[ ! -e $HOME/elsewhere/.obsidian ]]
	jq -e '.background == "#1a1b26" and (.ansi | length) == 16' "$herdr/themes/dotfiles.json" >/dev/null
	[[ $(readlink "$HOME/.codex/themes/dotfiles.tmTheme") == "$HOME/$current/theme/bat.tmTheme" ]]

	theme activate zed
	grep -q '"theme": "Dotfiles"' "$zed/settings.json"
	theme activate obsidian
	[[ $(jq -r .cssTheme "$vault/.obsidian/appearance.json") == Dotfiles ]]
	theme activate herdr
	grep -qx 'herdr-app do app.theme --name dotfiles' "$LOG"
	# A light theme reaches the same files.
	theme set catppuccin-latte
	jq -e '.themes[0].appearance == "light"' "$zed/themes/dotfiles.json" >/dev/null
	grep -q -- '--bold-color: #209fb5;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--italic-color: #40a02b;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--h5-color: #209fb5;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--list-marker-color: #209fb5;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--indentation-guide-width: 2px;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	grep -q -- '--checklist-done-color: #40a02b;' "$vault/.obsidian/themes/Dotfiles/theme.css"
	printf '{\n  "theme": { "mode": "system", "light": "One Light", "dark": "One Dark" }\n}\n' >"$zed/settings.json"
	theme activate zed 2>/dev/null && exit 1
	grep -q '"mode": "system"' "$zed/settings.json"
	rm "$tmp/bin/herdr-app"
}

# Firefox gets pywal's colour cache; Chrome a policy written through sudo, once per colour.
test_browsers() {
	local cache=$HOME/.cache/wal/colors.json policy=$tmp/policies/chrome
	theme set catppuccin
	cmp "$cache" "$HOME/$current/theme/pywal-colors.json"
	jq -e 'has("wallpaper") and (.colors | length == 16 and
		.color0 == "#1e1e2e" and .color7 == "#cdd6f4" and
		.color10 == "#cba6f7" and .color13 == "#cba6f7")' "$cache" >/dev/null
	grep -qx 'pywalfox <dark>' "$LOG"
	grep -qx 'pywalfox <update>' "$LOG"
	# Without the root helper there is no sudo call.
	if grep -q '^sudo' "$LOG"; then exit 1; fi

	mkdir -p "$policy"
	export THEME_BROWSER_POLICY_DIRS=$policy$'\n'$tmp/policies/brave
	export THEME_BROWSER_POLICY_HELPER=$tmp/policy-helper
	printf '%s\n' '#!/bin/sh' 'exit 0' >"$THEME_BROWSER_POLICY_HELPER"
	# This sudo plays root: it records the call and writes like the helper.
	# Replace the link to record rather than writing through it.
	rm "$tmp/bin/sudo"
	cat >"$tmp/bin/sudo" <<'STUB'
#!/usr/bin/env bash
echo "sudo $*" >>"$LOG"
[[ ! -e $SUDO_DENIED ]] || exit 1
printf '{"BrowserThemeColor": "#%s"}\n' "$3" >"${THEME_BROWSER_POLICY_DIRS%%$'\n'*}/dotfiles-theme.json"
STUB
	# shellcheck disable=SC2016
	printf '%s\n' '#!/bin/sh' '[ "$2" = chrome ]' >"$tmp/bin/pgrep"
	ln -sf record "$tmp/bin/google-chrome-stable"
	chmod +x "$THEME_BROWSER_POLICY_HELPER" "$tmp/bin/sudo" "$tmp/bin/pgrep"
	export SUDO_DENIED=$tmp/sudo-denied

	theme set catppuccin
	grep -qx "sudo -n $THEME_BROWSER_POLICY_HELPER 332e46" "$LOG"
	[[ $(<"$policy/dotfiles-theme.json") == '{"BrowserThemeColor": "#332e46"}' && ! -e $tmp/policies/brave ]]
	grep -qx 'google-chrome-stable <--refresh-platform-policy> <--no-startup-window>' "$LOG"
	theme refresh
	[[ $(grep -c '^sudo' "$LOG") == 1 ]]
	theme set catppuccin-latte
	grep -qx "sudo -n $THEME_BROWSER_POLICY_HELPER e3dbf4" "$LOG"
	[[ $(<"$policy/dotfiles-theme.json") == '{"BrowserThemeColor": "#e3dbf4"}' ]]
	grep -qx 'pywalfox <light>' "$LOG"
	jq -e '.colors | .color0 == "#4c4f69" and .color7 == "#eff1f5" and
		.color3 == "#8839ef" and .color5 == "#8839ef"' "$cache" >/dev/null

	# Without the sudo rule the switch reports the browser and carries on.
	touch "$SUDO_DENIED"
	theme set catppuccin 2>"$tmp/stderr" || true
	grep -q 'sudo has no passwordless rule' "$tmp/stderr"
	[[ $(theme current --folder) == catppuccin ]]

	# On Omarchy, Omarchy's own setter writes the policy.
	rm "$SUDO_DENIED"
	printf '%s\n' '#!/bin/sh' 'exit 0' >"$tmp/bin/omarchy-theme-set"
	chmod +x "$tmp/bin/omarchy-theme-set"
	local before
	before=$(grep -c '^sudo' "$LOG")
	theme set catppuccin-latte
	[[ $(grep -c '^sudo' "$LOG") == "$before" ]]
	rm "$tmp/bin/omarchy-theme-set" "$tmp/bin/pgrep" "$tmp/bin/google-chrome-stable" "$tmp/bin/sudo"
	ln -s record "$tmp/bin/sudo"
	unset THEME_BROWSER_POLICY_DIRS SUDO_DENIED
	export THEME_BROWSER_POLICY_HELPER=$tmp/no-policy-helper
}

# The menu starts on the current theme, previews palettes and applies the pick.
test_menu() {
	local out position
	cat >"$tmp/bin/fzf" <<'STUB'
#!/usr/bin/env bash
[[ -z ${FZF_DEFAULT_OPTS_FILE:-} || -r $FZF_DEFAULT_OPTS_FILE ]] || exit 2
line=fzf
line+=$(printf ' <%s>' "$@")
printf '%s\n' "$line" >>"$LOG"
cat >"$tmp_list"
[[ -n ${FZF_PICK:-} ]] || exit 130
printf '%s\n' "$FZF_PICK"
STUB
	chmod +x "$tmp/bin/fzf"
	export tmp_list=$tmp/fzf-list
	theme set catppuccin

	: >"$LOG"
	FZF_DEFAULT_OPTS_FILE="$tmp/retired-fzf.opts" FZF_PICK='Catppuccin Latte' theme menu --in-terminal </dev/null
	[[ $(theme current --folder) == catppuccin-latte ]]
	grep -qx 'Catppuccin Latte' "$tmp_list"
	position=$(grep -nxF Catppuccin "$tmp_list" | cut -d: -f1)
	grep -q '^fzf .*<Current: Catppuccin>' "$LOG"
	grep -qF "<load:pos($position)>" "$LOG"
	grep -q "<--preview> <.*/theme-menu --preview {}>" "$LOG"

	# Closing the list changes nothing; a failed switch is reported.
	theme menu --in-terminal </dev/null
	[[ $(theme current --folder) == catppuccin-latte ]]
	if FZF_PICK=Nope theme menu --in-terminal </dev/null 2>/dev/null; then exit 1; fi

	out=$(theme menu --preview 'Catppuccin Latte')
	grep -qx 'Catppuccin Latte (light)' <<<"$out"
	grep -qF $'\e[48;2;239;241;245m' <<<"$out"
	grep -q 'background  *#eff1f5' <<<"$out"
	# A theme with only an alacritty.toml is converted for the preview.
	out=$(theme menu --preview Legacy)
	grep -q 'red  *#d20f39' <<<"$out"
	grep -qx 'No palette to preview.' <<<"$(theme menu --preview Nope)"

	# Without fzf the menu numbers the themes; Ctrl+D closes it.
	position=$(theme list | grep -nxF Catppuccin | cut -d: -f1)
	THEME_MENU_FZF=no-such-fzf theme menu --in-terminal <<<"$position" 2>/dev/null
	[[ $(theme current --folder) == catppuccin ]]
	THEME_MENU_FZF=no-such-fzf theme menu --in-terminal </dev/null 2>/dev/null
	[[ $(theme current --folder) == catppuccin ]]

	# From a desktop shortcut it opens itself in a terminal.
	ln -s record "$tmp/bin/xdg-terminal-exec"
	: >"$LOG"
	theme menu </dev/null >/dev/null
	grep -qx "xdg-terminal-exec <$PWD/dots/theme/bin/theme-menu> <--in-terminal>" "$LOG"
	rm "$tmp/bin/xdg-terminal-exec" "$tmp/bin/fzf"
	unset tmp_list
}

# Refuse URLs that would run a helper, names that escape the folder, and bundled removals.
test_install_and_remove() {
	if theme install 'ext::sh -c touch% pwned' 2>/dev/null; then exit 1; fi
	if theme install '--upload-pack=touch pwned' 2>/dev/null; then exit 1; fi
	if theme install 'https://example.invalid/..' 2>/dev/null; then exit 1; fi
	[[ ! -e pwned ]]
	if theme remove catppuccin 2>/dev/null; then exit 1; fi
	theme set plain
	theme remove plain >/dev/null
	[[ ! -e $HOME/.config/theme/themes/plain && $(theme current --folder) == catppuccin ]]
}

# Debian's mawk renders the same files as gawk.
test_awk_variants() {
	local impl dir
	for impl in gawk mawk; do
		command -v "$impl" >/dev/null || continue
		mkdir -p "$tmp/$impl"
		ln -sf "$(command -v "$impl")" "$tmp/$impl/awk"
		PATH="$tmp/$impl:$PATH" theme set catppuccin-latte
		dir=$tmp/rendered-$impl
		cp -R "$HOME/$current/theme" "$dir"
	done
	if [[ -d $tmp/rendered-gawk && -d $tmp/rendered-mawk ]]; then
		diff -r "$tmp/rendered-gawk" "$tmp/rendered-mawk"
	fi
}

# The Neovim spec reads the current theme and falls back to Mocha without one.
test_neovim_spec() {
	local spec=$PWD/dots/nvim-lazyvim/lua/plugins/colorscheme.lua script
	command -v nvim >/dev/null || return 0
	script="local s = dofile('$spec'); io.stdout:write(s[#s].opts.colorscheme)"
	theme set catppuccin-latte
	[[ $(nvim --headless --clean -c "lua $script" -c 'qa!' 2>&1) == catppuccin-latte ]]
	rm -rf "${HOME:?}/.local/state/theme"
	[[ $(nvim --headless --clean -c "lua $script" -c 'qa!' 2>&1) == catppuccin-mocha ]]
}

main() {
	cd "$(dirname "$0")/.."
	tmp=$(mktemp -d)
	trap 'rm -rf -- "$tmp"' EXIT
	trap 'echo "Failed at line $LINENO" >&2' ERR
	export HOME=$tmp/home LOG=$tmp/log XDG_RUNTIME_DIR=$tmp/runtime
	unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_STATE_HOME BAT_CONFIG_DIR CLAUDE_CONFIG_DIR CODEX_HOME DBUS_SESSION_BUS_ADDRESS HERDR_APP_HOME NOCTALIA_CONFIG_HOME
	# Never read the host's Omarchy themes or reach its browser policy helper.
	export OMARCHY_PATH=$tmp/omarchy-share THEME_BROWSER_POLICY_HELPER=$tmp/no-policy-helper
	mkdir -p "$HOME" "$tmp/bin"
	mkdir -m 700 "$XDG_RUNTIME_DIR"
	printf '%s\n' '#!/bin/sh' 'exit 1' >"$tmp/bin/noctalia"
	chmod +x "$tmp/bin/noctalia"
	cat >"$tmp/bin/record" <<'STUB'
#!/usr/bin/env bash
# Preserve argument boundaries so tests can distinguish one path from two.
# Setters run in parallel, so each line is appended in a single write.
line=${0##*/}
(($# == 0)) || line+=$(printf ' <%s>' "$@")
printf '%s\n' "$line" >>"$LOG"
# pkill reports that nothing matched, as on a machine without the app running,
# and sudo that it needs a password.
[[ ${0##*/} != pkill && ${0##*/} != sudo ]]
STUB
	chmod +x "$tmp/bin/record"
	# Editors, gsettings, Pywalfox and sudo are recorded too, never the host's own.
	for tool in pkill bat batcat code code-insiders codium cursor gsettings dconf pywalfox sudo; do
		ln -s record "$tmp/bin/$tool"
	done
	export PATH="$tmp/bin:$PWD/dots/bin:$PATH"

	test_bundled
	test_palette_only
	test_installed_theme
	test_legacy_theme
	test_backgrounds
	test_agents_and_hooks
	test_editors_and_gnome
	test_noctalia
	test_omarchy
	test_desktop_apps
	test_browsers
	test_menu
	test_install_and_remove
	test_awk_variants
	test_neovim_spec
	echo "Theme tests passed"
}

main "$@"
