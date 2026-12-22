#!/usr/bin/env bash
# shellcheck disable=SC2016 # Fixture commands expand variables in their child shells.
# Test generation, import and shell prompt refresh without touching the host.
set -euo pipefail
cd "$(dirname "$0")/../dots"
home=$(mktemp -d)
trap 'rm -rf "$home"' EXIT
export HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state
export CLAUDE_CONFIG_DIR=$home/.claude CODEX_HOME=$home/.codex BAT_CONFIG_DIR=$home/config/bat
unset FZF_DEFAULT_OPTS_FILE DISPLAY WAYLAND_DISPLAY
mkdir "$XDG_CONFIG_HOME"
cp -R shell fish "$XDG_CONFIG_HOME/"
active=$XDG_CONFIG_HOME/theme/current
mkdir -p "$XDG_CONFIG_HOME/opencode"
opencode_settings=$XDG_CONFIG_HOME/opencode/cli.json
printf '%s\n' '{"theme":{"name":"system","mode":"system"},"testSetting":true}' >"$opencode_settings"
bin/theme dark
grep -q '#1e1e2e' "$active/fzf.opts"
for interpreter in bash zsh; do
	"$interpreter" -c '
        source shell/env.sh
        [[ $LS_COLORS == *"137;180;250"* ]] || exit 1
        bin/theme light
        _dotfiles_colors
        [[ $LS_COLORS == *"30;102;245"* && $FZF_DEFAULT_OPTS_FILE == */current/fzf.opts ]]
    '
	bin/theme dark
done
fish --no-config -c '
    source fish/config.fish
    test "$fish_color_command" = 89b4fa; or exit 1
    bin/theme light
    emit fish_prompt
    test "$fish_color_command" = 1e66f5; and string match -q "*30;102;245*" "$LS_COLORS"
'
jq -e '.base == "light"' "$CLAUDE_CONFIG_DIR/themes/dotfiles.json"
jq -e '.heading.color == "#1e66f5"' "$active/glow.json"
if command -v fzf >/dev/null; then
	echo choice | FZF_DEFAULT_OPTS_FILE="$active/fzf.opts" fzf --filter=choice
fi

# Exercise the bundled palettes and verify the variants with the real parser.
for row in 'gruvbox dark #7daea3 jpg' 'tokyo-night dark #7aa2f7 png' 'gruvbox-light light #458588 png'; do
	read -r id mode accent ext <<<"$row"
	[[ -s ../themes/$id/backgrounds/$id.$ext ]]
	bin/theme set "$id"
	opencode_name=gruvbox
	if [[ $id == tokyo-night ]]; then opencode_name=tokyonight; fi
	jq -e --arg name "$opencode_name" --arg mode "$mode" '.theme == {$name, $mode} and .testSetting' "$opencode_settings" >/dev/null
	grep -q "pointer:$accent" "$active/fzf.opts"
	jq -e --arg mode "$mode" --arg accent "$accent" '.[$mode].primary == $accent' "$active/noctalia.json"
	if command -v noctalia >/dev/null; then
		noctalia theme --theme-json "$active/noctalia.json" "--$mode" | jq -e --arg accent "$accent" '.primary == $accent'
	fi
done
bin/theme light
mkdir -p "$home/sample/backgrounds"
echo 'accent = "invalid"' >"$home/sample/colors.toml"
if bin/theme import "$home/sample" dark; then exit 1; fi
[[ $(bin/theme current) == catppuccin-latte ]]
cp theme/palettes/mocha.toml "$home/sample/colors.toml"
echo 'touch "$HOME/unexpected"' >>"$home/sample/colors.toml"
cp ../themes/catppuccin-mocha/backgrounds/catppuccin-mocha.png "$home/sample/backgrounds/sample.png"
bin/theme import "$home/sample" dark
bin/theme set sample
jq -e '.theme == {"name":"system","mode":"system"} and .testSetting' "$opencode_settings" >/dev/null
[[ ! -e $home/unexpected && -f $XDG_STATE_HOME/theme/imports/sample/background.png ]]
jq -e '.dark.primary == "#89b4fa"' "$active/noctalia.json"
if command -v noctalia >/dev/null; then
	noctalia theme --theme-json "$active/noctalia.json" --dark | jq -e '.primary == "#89b4fa"'
fi
bin/theme rollback
[[ $(bin/theme current) == catppuccin-latte ]]
echo "Theme tests passed"
