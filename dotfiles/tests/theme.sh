#!/usr/bin/env bash
# Exercise the theme command in a temporary home.
# Recording stand-ins replace pkill and bat, so no running app is signalled.
set -Eeuo pipefail

current=.local/state/theme/current

# Apply both bundled themes and check what each app reads.
test_bundled() {
	local dir=$HOME/$current/theme
	grep -qx 'Catppuccin Latte' <<<"$(theme list)"
	theme set catppuccin
	[[ $(theme current) == Catppuccin && $(theme color mode) == dark ]]
	if grep -rl '{{' "$dir"; then exit 1; fi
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
	if grep -rl '{{' "$dir"; then exit 1; fi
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
	mkdir -p "$backgrounds"
	: >"$backgrounds/a.png"
	: >"$backgrounds/b.png"
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/a.png" ]]
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/b.png" ]]
	theme refresh
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/b.png" ]]
	theme set catppuccin-latte
	[[ ! -e $HOME/$current/background ]]
	theme set catppuccin
	[[ $(readlink "$HOME/$current/background") == "$backgrounds/b.png" ]]
}

# Agents get the generated theme once their config exists, and select it on request.
test_agents_and_hooks() {
	mkdir -p "$HOME/.claude" "$HOME/.pi/agent" "$HOME/.config/theme/hooks/theme-set.d"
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
	export HOME=$tmp/home LOG=$tmp/log
	unset XDG_CONFIG_HOME XDG_STATE_HOME BAT_CONFIG_DIR CLAUDE_CONFIG_DIR
	mkdir -p "$HOME" "$tmp/bin"
	cat >"$tmp/bin/record" <<'STUB'
#!/usr/bin/env bash
# Preserve argument boundaries so tests can distinguish one path from two.
printf '%s' "${0##*/}" >>"$LOG"
printf ' <%s>' "$@" >>"$LOG"
echo >>"$LOG"
# pkill reports that nothing matched, as on a machine without the app running.
[[ ${0##*/} != pkill ]]
STUB
	chmod +x "$tmp/bin/record"
	for tool in pkill bat batcat; do
		ln -s record "$tmp/bin/$tool"
	done
	export PATH="$tmp/bin:$PWD/dots/bin:$PATH"

	test_bundled
	test_palette_only
	test_installed_theme
	test_legacy_theme
	test_backgrounds
	test_agents_and_hooks
	test_install_and_remove
	test_awk_variants
	test_neovim_spec
	echo "Theme tests passed"
}

main "$@"
